import argparse
from datetime import date
from pathlib import Path


MEMO_PATH = Path(__file__).resolve().parent.parent / "memo.md"


def main():
    parser = argparse.ArgumentParser(description="memo.md に日付つきで一行追記します。")
    parser.add_argument("text", nargs="+", help="追記する文")
    args = parser.parse_args()
    message = " ".join(args.text)
    if not message.strip() or message.splitlines() != [message]:
        parser.error("空でない一行の文を指定してください。")

    entry = f"- {date.today().isoformat()} {message}\n".encode("utf-8")
    with MEMO_PATH.open("a+b") as memo:
        memo.seek(0, 2)
        if memo.tell():
            memo.seek(-1, 2)
            if memo.read(1) != b"\n":
                entry = b"\n" + entry
        memo.write(entry)


if __name__ == "__main__":
    main()
