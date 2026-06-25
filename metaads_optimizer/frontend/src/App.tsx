import { useEffect, useState } from "react";

export default function App() {
  const [bridge, setBridge] = useState("verificando...");

  useEffect(() => {
    setBridge((window as any).zero ? "disponible" : "no habilitado");
  }, []);

  return (
    <main>
      <p className="eyebrow">zero-native + React</p>
      <h1>Metaads Optimizer</h1>
      <p className="lede">Optimizá tus campañas de Meta Ads desde el escritorio.</p>
      <div className="card">
        <span>Puente nativo</span>
        <strong>{bridge}</strong>
      </div>
    </main>
  );
}
