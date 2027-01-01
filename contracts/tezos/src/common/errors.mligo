type t = string

let undefined_token : string = "FA2_TOKEN_UNDEFINED"

let ins_balance : string = "FA2_INSUFFICIENT_BALANCE"

let no_transfer : string = "FA2_TX_DENIED"

let not_owner : string = "FA2_NOT_OWNER"

let not_operator : string = "FA2_NOT_OPERATOR"

let not_supported : string = "FA2_OPERATORS_UNSUPPORTED"

let rec_hook_fail : string = "FA2_RECEIVER_HOOK_FAILED"

let send_hook_fail : string = "FA2_SENDER_HOOK_FAILED"

let rec_hook_undef : string = "FA2_RECEIVER_HOOK_UNDEFINED"

let send_hook_under : string = "FA2_SENDER_HOOK_UNDEFINED"

let fa2_insufficient_balance : string = "FA2_INSUFFICIENT_BALANCE"

let fa2_insufficient_shares : string = "FA2_INSUFFICIENT_SHARES"

let lp_insufficient_liquidity : string = "INSUFFICIENT_LIQUIDITY"

let lp_not_admin : string = "NOT_ADMIN"

let lp_zero_amount : string = "AMOUNT_MUST_BE_POSITIVE"

let lp_no_tez : string = "NO_TEZ_EXPECTED"

let lp_already_staked : string = "ALREADY_STAKED"

let lp_insufficient_stake : string = "INSUFFICIENT_STAKE"

let lp_stake_locked : string = "STAKE_LOCKED"

let lp_invalid_token : string = "INVALID_TOKEN"

let only_sender_manage_operators : string =
  "The sender can only manage operators for his own token"
