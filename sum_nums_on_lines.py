#!/usr/bin/env python3
import argparse
import sys
from typing import TextIO

verbose = False


def sum_stream_values(stream: TextIO) -> int | float:
    total = 0.0
    for line in stream:
        parts = line.lstrip().split()
        if not parts:
            if verbose:
                print("No parts, skipping")
            continue
        try:
            value = float(parts[0])
        except ValueError:
            if verbose:
                print("Could not convert: ", parts[0])
            continue

        if verbose:
            print(f"Adding {value}")
        total += value

    return int(total) if total.is_integer() else total


def get_total(args) -> int | float:
    global verbose
    verbose = args.verbose

    if args.filename is None:
        total = sum_stream_values(sys.stdin)
    else:
        with open(args.filename, encoding="utf-8") as f:
            total = sum_stream_values(f)
    return total


def main() -> None:
    parser = argparse.ArgumentParser(description="Sum numbers on newline-separated lines from a file or stdin.")
    parser.add_argument("filename", nargs="?", help="Path to input file")
    parser.add_argument("-v", "--verbose", action="store_true")
    args = parser.parse_args()

    if args.filename is None:
        if sys.stdin.isatty():
            parser.error("no input file provided and stdin is empty (pipe data or pass a filename)")

    print(f"Total is: {get_total(args)}")


if __name__ == "__main__":
    main()
