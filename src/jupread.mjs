import { Buffer } from "buffer";
if (!globalThis.Buffer) globalThis.Buffer = Buffer;
import { Connection, PublicKey, TransactionMessage, VersionedTransaction } from "@solana/web3.js";
import { getVaultsProgram, getCurrentPosition } from "@jup-ag/lend/borrow";
import { borrowPda, liquidityPda } from "@jup-ag/lend";
export async function readJupiter({ vaultId, positionId, rpc, payer }) {
  const c = new Connection(rpc || "https://api.mainnet-beta.solana.com", "confirmed");
  const signer = new PublicKey(payer || "HEyJLdMfZhhQ7FHCtjD5DWDFNFQhaeAVAsHeWqoY6dSD");
  const prog = getVaultsProgram({ connection: c, signer });
  const cfg = await prog.account.vaultConfig.fetch(borrowPda.getVaultConfig(vaultId, "main"));
  const ix = await prog.methods.getExchangePrices().accounts({
    vaultState: borrowPda.getVaultState(vaultId, "main"), vaultConfig: borrowPda.getVaultConfig(vaultId, "main"),
    supplyTokenReserves: liquidityPda.getReserve(cfg.supplyToken, "main"), borrowTokenReserves: liquidityPda.getReserve(cfg.borrowToken, "main") }).instruction();
  const bh = await c.getLatestBlockhash();
  const tx = new VersionedTransaction(new TransactionMessage({ payerKey: signer, recentBlockhash: bh.blockhash, instructions: [ix] }).compileToV0Message());
  const r = await c.simulateTransaction(tx, { sigVerify: false, replaceRecentBlockhash: true });
  const log = (r.value.logs || []).find(l => l.startsWith("Program return:"));
  if (!log) throw new Error("Jupiter: нет ответа от контракта");
  const b = Buffer.from(log.split(" ")[3], "base64");
  const rd = o => { let x = 0n; for (let i = 15; i >= 0; i--) x = (x << 8n) + BigInt(b[o + i]); return x; };
  const vs = rd(32), vb = rd(48);
  const p = await getCurrentPosition({ vaultId, positionId, connection: c });
  const E = 10n ** 12n;
  const colRaw = BigInt(p.colRaw.toString()) * vs / E;
  const debtRaw = (BigInt(p.debtRaw.toString()) - BigInt(p.dustDebtRaw.toString())) * vb / E;
  return { colRaw9: colRaw.toString(), debtRaw9: debtRaw.toString(), liquidated: !!p.userLiquidationStatus };
}
