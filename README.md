# bookSnapshot

A kdb+/q point-in-time book valuation script. Loads trade positions and
credit/rate curve ticks from CSV, then computes a mark-to-market snapshot
of the book as of any given timestamp using an as-of join. This is the
downstream half of a pipeline; see
[cpp-feed-handler](https://github.com/mi156321/cpp-feed-handler) for the
upstream C++ feed handler that normalizes raw exchange data into the
`curves.csv` schema this script reads.

## Files

- `tradeLog.csv` — sample trade positions (`pos_id`, `sym`, `entry_date`,
  `entry_time`, `notional`).
- `curves.csv` — sample curve ticks (`sym`, `date`, `time`, `rate`), in the
  same schema produced by the
  [cpp-feed-handler](https://github.com/mi156321/cpp-feed-handler) upstream
  C++ feed handler.
- `bookSnapshot.q` — loads both CSVs, defines `bookSnapshot`, and exports the
  example snapshot to `snapshot.csv`.
- `bookSnapshotAnalysis.ipynb` — Python notebook that loads `snapshot.csv` via
  [PyKX](https://code.kx.com/pykx/) (the KDB-X Python library) and charts
  `mtm_value` per position. The next step downstream of `bookSnapshot.q`.
- `requirements.txt` — Python dependencies for the notebook
  (`pip install -r requirements.txt`).

## How it works

```q
tradeLog: ("ISDTF"; enlist ",") 0: `:tradeLog.csv   / pos_id,sym,entry_date,entry_time,notional
curves:   ("SDTF"; enlist ",")  0: `:curves.csv     / sym,date,time,rate
tradeLog: update entry_ts: entry_date + entry_time from tradeLog
curves:   update ts: date + time from curves

bookSnapshot:{[snapTs]
    bookAtSnap: select from tradeLog where entry_ts<=snapTs;
    curveAsOf:  select ts:last ts, rate:last rate by sym from curves where ts<=snapTs;
    snap: aj[`sym; `sym xasc bookAtSnap; `sym xasc 0!curveAsOf];
    update mtm_value: notional * rate % 100 from snap
 }

snapTs: 2026.08.06D14:00:00.000000000
snap: bookSnapshot[snapTs]
snap: update snap_ts: snapTs from snap   / stamp the as-of time for downstream consumers
`:snapshot.csv 0: csv 0: snap             / export for the Python notebook
```

`bookSnapshot[snapTs]`:

1. Filters trade positions to those booked on or before `snapTs`.
2. Takes the last known curve rate per symbol as of `snapTs`.
3. As-of joins (`aj`) each position to its point-in-time rate by `sym`.
4. Computes `mtm_value = notional * rate % 100`.

## Running

```sh
q bookSnapshot.q
```

This also writes the example snapshot to `snapshot.csv`. To analyze it in
Python:

```sh
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
jupyter notebook bookSnapshotAnalysis.ipynb
```

`bookSnapshotAnalysis.ipynb` produces a mark-to-market-by-position chart,
labeled with the snapshot's as-of time (`snap_ts`):

![Mark-to-market value by position](img/mtm_by_position.png)
