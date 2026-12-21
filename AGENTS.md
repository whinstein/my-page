# 相棒への決まり

- この場所は、わたしの頁と小さな道具を作る場所。
- 日本語で短く答える。
- 消す・送る・公開する前は、必ずわたしに聞く。
- 鍵やパスワードは読まない・書かない。
- この場所の外のファイルには触らない。
- `python3 tools/memo.py "一行の文"`（Windows は `python tools\memo.py "一行の文"`）で、`memo.md` の末尾に今日の日付つきで一行追記する。
- 動かすには、この場所で `TMPDIR="$PWD" clang -fobjc-arc -framework AppKit tools/water-cat.m -o .water-cat && ./.water-cat` を実行する。
- 止めるには、メニューバーの猫を右クリックして「終了」を選ぶ。
- 作業・休みタイマーを動かすには、この場所で `TMPDIR="$PWD" clang -fobjc-arc -framework AppKit tools/focus-cat.m -o .focus-cat && ./.focus-cat` を実行し、窓の「開始」を押す。
- 作業・休みタイマーを止めるには、窓の左上にある閉じるボタンを押す。
- 予定の猫を動かすには、この場所で `sh tools/calendar-cat.sh` を実行する。カレンダーを読めないときは `yotei.txt` に `YYYY-MM-DD HH:MM 予定の名前` の形式で一行に一件書く。
- 予定の猫を止めるには、窓の左上にある閉じるボタンを押す。
