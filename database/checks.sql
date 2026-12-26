-- integrity checks: the first must return 0, the others no rows
SELECT COALESCE(SUM(amount),0) AS ledger_total FROM ledger_entries;
SELECT t.id FROM transactions t LEFT JOIN ledger_entries e ON e.transaction_id=t.id
 GROUP BY t.id HAVING COUNT(e.id)<>2 OR SUM(e.amount)<>0;
SELECT w.id FROM wallets w JOIN ledger_entries e ON e.wallet_id=w.id WHERE w.type='user' GROUP BY w.id HAVING SUM(e.amount)<0;
