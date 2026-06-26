import { useState } from "react";

type AdAccount = {
  id: string;
  account_id: string;
  name: string;
  currency: string;
  account_status: number;
};

type AdAccountsResponse = {
  data?: AdAccount[];
  error?: { message: string };
};

declare global {
  interface Window {
    zero?: {
      invoke: (command: string, payload?: unknown) => Promise<unknown>;
    };
  }
}

export default function App() {
  const [accounts, setAccounts] = useState<AdAccount[]>([]);
  const [status, setStatus] = useState("");
  const [loading, setLoading] = useState(false);

  async function loadAccounts() {
    if (!window.zero) {
      setStatus("Puente nativo no disponible (corré la app con zig build run).");
      return;
    }
    setLoading(true);
    setStatus("Cargando cuentas…");
    try {
      const result = (await window.zero.invoke("meta.listAdAccounts")) as AdAccountsResponse;
      if (result.error) {
        setStatus("Error de Meta: " + result.error.message);
        setAccounts([]);
      } else {
        const data = result.data ?? [];
        setAccounts(data);
        setStatus(`${data.length} cuentas publicitarias`);
      }
    } catch (e) {
      setStatus("Error: " + (e instanceof Error ? e.message : String(e)));
    } finally {
      setLoading(false);
    }
  }

  return (
    <main>
      <p className="eyebrow">zero-native + React</p>
      <h1>Metaads Optimizer</h1>
      <p className="lede">Optimizá tus campañas de Meta Ads desde el escritorio.</p>

      <button className="primary" onClick={loadAccounts} disabled={loading}>
        {loading ? "Cargando…" : "Cargar cuentas publicitarias"}
      </button>

      {status && <p className="status">{status}</p>}

      <ul className="accounts">
        {accounts.map((account) => (
          <li key={account.id} className="card">
            <strong>{account.name}</strong>
            <span>
              {account.id} · {account.currency}
            </span>
          </li>
        ))}
      </ul>
    </main>
  );
}
