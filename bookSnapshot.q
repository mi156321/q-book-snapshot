/read tradeLog.csv
tradeLog: ("ISDTF"; enlist ",") 0: `:tradeLog.csv
/read curves.csv
curves: ("SDTF"; enlist ",") 0: `:curves.csv
tradeLog: update entry_ts: entry_date + entry_time from tradeLog

curves: update ts: date + time from curves

bookSnapshot:{[snapTs] bookAtSnap: select from tradeLog where entry_ts<=snapTs; curveAsOf: select ts:last ts, rate:last rate by sym from curves where ts<=snapTs; snap: aj[`sym; `sym xasc bookAtSnap; `sym xasc 0!curveAsOf]; update mtm_value: notional * rate % 100 from snap}

snapTs: 2026.08.06D14:00:00.000000000
snap: bookSnapshot[snapTs]
snap: update snap_ts: snapTs from snap
show snap

/export snapshot for downstream Python analysis
`:snapshot.csv 0: csv 0: snap
