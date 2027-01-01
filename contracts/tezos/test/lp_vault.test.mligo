#import "../src/LPVault.mligo" "Vault"
#import "../src/FA2.mligo" "FA2"

module Test = Test.Next

(* The FA2 token of this repository, exposed with the entrypoints used here. *)
module Token = struct
  [@entry]
  let transfer (p : FA2.transfer) (s : FA2.storage)
  : operation list * FA2.storage =
    FA2.transfer p s

  [@entry]
  let update_operators (p : FA2.update_operators) (s : FA2.storage)
  : operation list * FA2.storage =
    FA2.update_ops p s
end

let assert = Assert.assert

(* Account 0 bakes, account 1 is the admin, accounts 2 and 3 are providers.
   The admin and both providers start with 300 tokens. *)
let setup () =
  let () = Test.State.reset 4n ([] : tez list) in
  let admin = Test.Account.address 1n in
  let alice = Test.Account.address 2n in
  let bob = Test.Account.address 3n in
  let token_storage : FA2.storage =
    {ledger = Big_map.literal [(admin, 300n); (alice, 300n); (bob, 300n)];
     token_metadata =
       {token_id = 0n; token_info = (Map.empty : (string, bytes) map)};
     operators = (Big_map.empty : (address, address set) big_map)} in
  let token = Test.Originate.contract (contract_of Token) token_storage 0tez in
  let token_address = Test.Typed_address.to_address token.taddr in
  let vault_storage : Vault.storage =
    {admin = admin;
     token = token_address;
     lp_shares = (Big_map.empty : (address, nat) big_map);
     stakes = (Big_map.empty : (address, Vault.stake_info) big_map);
     total_liquidity = 0n;
     total_staked = 0n} in
  let vault = Test.Originate.contract (contract_of Vault) vault_storage 0tez in
  let vault_address = Test.Typed_address.to_address vault.taddr in
  let approve (owner : address) =
    let () = Test.State.set_source owner in
    let update : FA2.update_operators contract =
      Test.Typed_address.get_entrypoint "update_operators" token.taddr in
    let ops : FA2.update_operators =
      [Add_operator {owner = owner; operator = vault_address; token_id = 0n}] in
    let _ = Test.Contract.transfer_exn update ops 0tez in
    () in
  let () = approve admin in
  let () = approve alice in
  let () = approve bob in
  (token.taddr, vault.taddr, vault_address, admin, alice, bob)

type token_address = (Token parameter_of, FA2.storage) typed_address

type vault_address = (Vault parameter_of, Vault.storage) typed_address

let balance (token : token_address) (owner : address) : nat =
  let s : FA2.storage = Test.Typed_address.get_storage token in
  match Big_map.find_opt owner s.ledger with
    Some n -> n
  | None -> 0n

let shares (vault : vault_address) (owner : address) : nat =
  let s : Vault.storage = Test.Typed_address.get_storage vault in
  match Big_map.find_opt owner s.lp_shares with
    Some n -> n
  | None -> 0n

let call
  (type p)
  (vault : vault_address)
  (who : address)
  (name : string)
  (param : p)
: test_exec_result =
  let () = Test.State.set_source who in
  let c : p contract = Test.Typed_address.get_entrypoint name vault in
  Test.Contract.transfer c param 0tez

let ok (result : test_exec_result) : unit =
  match result with
    Success _ -> ()
  | Fail _ -> failwith "the call should succeed"

let fails_with (result : test_exec_result) (error : string) : unit =
  match result with
    Fail (Rejected (actual, _)) ->
      assert (Test.Compare.eq actual (Test.Michelson.eval error))
  | Fail _ -> failwith "unexpected failure"
  | Success _ -> failwith "the call should fail"

let test_each_provider_gets_only_their_shares =
  let (token, vault, vault_address, _, alice, bob) = setup () in
  let () = ok (call vault alice "provide_liquidity" 100n) in
  let () = ok (call vault bob "provide_liquidity" 300n) in
  let () = ok (call vault alice "remove_liquidity" 100n) in
  let () = assert (balance token alice = 300n) in
  let () = fails_with (call vault alice "remove_liquidity" 1n)
      "FA2_INSUFFICIENT_SHARES" in
  let () = ok (call vault bob "remove_liquidity" 300n) in
  let () = assert (balance token bob = 300n) in
  assert (balance token vault_address = 0n)

let test_staked_shares_are_locked =
  let (token, vault, vault_address, _, alice, _) = setup () in
  let () = ok (call vault alice "provide_liquidity" 100n) in
  let () = ok (call vault alice "stake" ({amount = 60n; duration = 0n} : Vault.stake_param)) in
  let () = assert (shares vault alice = 40n) in
  let () = fails_with (call vault alice "remove_liquidity" 41n)
      "FA2_INSUFFICIENT_SHARES" in
  let () = fails_with (call vault alice "stake" ({amount = 1n; duration = 0n} : Vault.stake_param))
      "ALREADY_STAKED" in
  let () = ok (call vault alice "remove_liquidity" 40n) in
  let () = ok (call vault alice "unstake" 60n) in
  let () = fails_with (call vault alice "unstake" 1n) "INSUFFICIENT_STAKE" in
  let () = assert (balance token alice = 300n) in
  assert (balance token vault_address = 0n)

let test_stake_cannot_be_withdrawn_early =
  let (_, vault, _, _, alice, _) = setup () in
  let () = ok (call vault alice "provide_liquidity" 100n) in
  let () = ok (call vault alice "stake" ({amount = 100n; duration = 86400n} : Vault.stake_param)) in
  fails_with (call vault alice "unstake" 100n) "STAKE_LOCKED"

let test_bridge_transfer_is_admin_only =
  let (token, vault, _, admin, alice, bob) = setup () in
  let () = fails_with
      (call vault alice "bridge_transfer" ({user = bob; amount = 10n} : Vault.bridge_param))
      "NOT_ADMIN" in
  let () = ok (call vault admin "bridge_transfer" ({user = bob; amount = 10n} : Vault.bridge_param)) in
  let () = assert (shares vault bob = 10n) in
  assert (balance token admin = 290n)

let test_zero_amount_is_rejected =
  let (_, vault, _, _, alice, _) = setup () in
  fails_with (call vault alice "provide_liquidity" 0n) "AMOUNT_MUST_BE_POSITIVE"
