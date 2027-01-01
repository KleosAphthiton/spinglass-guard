#!/usr/bin/env python3
"""Off-chain stress monitor for SpinGlassGuard (uses Foundry `cast`).

Usage:
  GUARD_ADDRESS=0x... MAINNET_RPC_URL=... python3 script/monitor_guard.py --interval 60

Reads currentEnergy() and prints status. Never prints the RPC URL.
"""
import argparse
import os
import subprocess
import sys
import time


def cast_call(rpc, addr, sig):
    out = subprocess.check_output(
        ["cast", "call", addr, sig, "--rpc-url", rpc],
        text=True,
    ).strip()
    parts = [p.strip() for p in out.splitlines() if p.strip()]
    return [int(p) for p in parts]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--interval", type=int, default=60)
    ap.add_argument("--warn-cooling", type=int, default=5 * 10**17)
    args = ap.parse_args()

    rpc = os.environ.get("MAINNET_RPC_URL")
    addr = os.environ.get("GUARD_ADDRESS")
    if not rpc or not addr:
        sys.exit("Set MAINNET_RPC_URL and GUARD_ADDRESS env vars")

    while True:
        try:
            e, s1, s2, c = cast_call(
                rpc, addr, "currentEnergy()(uint256,uint256,uint256,uint256)"
            )
            if c == 0:
                status = "CRITICAL"
            elif c < args.warn_cooling:
                status = "THROTTLED"
            else:
                status = "NORMAL"
            print(
                f"[{time.strftime('%H:%M:%S')}] {status} "
                f"H={e/1e18:.4f} s1={s1/1e18:.4f} s2={s2/1e18:.4f} cooling={c/1e18:.4f}",
                flush=True,
            )
        except Exception as ex:
            print(f"error: {ex}", file=sys.stderr, flush=True)
        time.sleep(args.interval)


if __name__ == "__main__":
    main()
