(** 
    This file implement a liquidity pool contract on Tezos.
    It follows contracts/ethereum/contracts/LPVault.sol: one share per token,
    staked shares leave the pool until they are unstaked, and only the admin can
    call bridge_transfer. Tokens are moved with the FA2.mligo transfer
    entrypoint, so providers must first add the vault as an operator.
*)

#import "common/errors.mligo" "Errors"
#import "FA2.mligo" "FA2"

type stake_info =
  {
   amount : nat;
   timestamp : timestamp;
   duration : nat
  }

type storage =
  {
   admin : address;
   token : address;
   lp_shares : (address, nat) big_map;
   stakes : (address, stake_info) big_map;
   total_liquidity : nat;
   total_staked : nat
  }

type bridge_param =
  {
   user : address;
   amount : nat
  }

type stake_param =
  {
   amount : nat;
   duration : nat
  }

let check_call (amount : nat) : unit =
  let () = assert_with_error (Tezos.get_amount () = 0mutez) Errors.lp_no_tez in
  assert_with_error (amount > 0n) Errors.lp_zero_amount

let shares_of (owner : address) (s : storage) : nat =
  match Big_map.find_opt owner s.lp_shares with
    Some n -> n
  | None -> 0n

let token_transfer
  (from_ : address)
  (to_ : address)
  (amount : nat)
  (s : storage)
: operation =
  let token_contract : FA2.transfer contract =
    match Tezos.get_entrypoint_opt "%transfer" s.token with
      Some c -> c
    | None -> failwith Errors.lp_invalid_token in
  let param : FA2.transfer =
    [{from_ = from_; tx = [{to_ = to_; amount = amount}]}] in
  Tezos.transaction param 0mutez token_contract

let add_shares (owner : address) (amount : nat) (s : storage) : storage =
  let lp_shares =
    Big_map.update owner (Some (shares_of owner s + amount)) s.lp_shares in
  {s with lp_shares = lp_shares; total_liquidity = s.total_liquidity + amount}

let remove_shares (owner : address) (amount : nat) (s : storage) : storage =
  let shares = shares_of owner s in
  let () = assert_with_error (shares >= amount) Errors.fa2_insufficient_shares in
  let lp_shares =
    Big_map.update owner (Some (abs (shares - amount))) s.lp_shares in
  {s with
    lp_shares = lp_shares;
    total_liquidity = abs (s.total_liquidity - amount)}

[@entry]
let provide_liquidity (amount : nat) (s : storage) : operation list * storage =
  let () = check_call amount in
  let sender_ = Tezos.get_sender () in
  let s = add_shares sender_ amount s in
  [token_transfer sender_ (Tezos.get_self_address ()) amount s], s

[@entry]
let remove_liquidity (shares : nat) (s : storage) : operation list * storage =
  let () = check_call shares in
  let sender_ = Tezos.get_sender () in
  let s = remove_shares sender_ shares s in
  [token_transfer (Tezos.get_self_address ()) sender_ shares s], s

[@entry]
let bridge_transfer (p : bridge_param) (s : storage)
: operation list * storage =
  let sender_ = Tezos.get_sender () in
  let () = assert_with_error (sender_ = s.admin) Errors.lp_not_admin in
  let () = check_call p.amount in
  let s = add_shares p.user p.amount s in
  [token_transfer sender_ (Tezos.get_self_address ()) p.amount s], s

[@entry]
let stake (p : stake_param) (s : storage) : operation list * storage =
  let () = check_call p.amount in
  let sender_ = Tezos.get_sender () in
  let () =
    match Big_map.find_opt sender_ s.stakes with
      Some current ->
        assert_with_error (current.amount = 0n) Errors.lp_already_staked
    | None -> () in
  let s = remove_shares sender_ p.amount s in
  let info : stake_info =
    {amount = p.amount; timestamp = Tezos.get_now (); duration = p.duration} in
  let stakes = Big_map.update sender_ (Some info) s.stakes in
  [], {s with stakes = stakes; total_staked = s.total_staked + p.amount}

[@entry]
let unstake (amount : nat) (s : storage) : operation list * storage =
  let () = check_call amount in
  let sender_ = Tezos.get_sender () in
  let info : stake_info =
    match Big_map.find_opt sender_ s.stakes with
      Some info -> info
    | None -> failwith Errors.lp_insufficient_stake in
  let () =
    assert_with_error (info.amount >= amount) Errors.lp_insufficient_stake in
  let () =
    assert_with_error
      (Tezos.get_now () >= info.timestamp + int info.duration)
      Errors.lp_stake_locked in
  let info : stake_info = {info with amount = abs (info.amount - amount)} in
  let stakes = Big_map.update sender_ (Some info) s.stakes in
  let s =
    {s with stakes = stakes; total_staked = abs (s.total_staked - amount)} in
  [token_transfer (Tezos.get_self_address ()) sender_ amount s], s
