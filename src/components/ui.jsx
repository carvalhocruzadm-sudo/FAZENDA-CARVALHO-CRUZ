import { useEffect, useRef } from "react";

const P = {
  painel: "M3 12l9-9 9 9M5 10v10h5v-6h4v6h5V10",
  cultura: "M12 22V10M12 10c0-4 3-7 7-7 0 4-3 7-7 7zM12 14c0-3-2.5-5.5-6-5.5 0 3.5 2.5 5.5 6 5.5z",
  mapa: "M9 4L3 6v14l6-2 6 2 6-2V4l-6 2-6-2zM9 4v14M15 6v14",
  casa: "M3 10.5L12 4l9 6.5V20a1 1 0 01-1 1h-5v-6H9v6H4a1 1 0 01-1-1z",
  pessoas: "M17 20v-2a4 4 0 00-4-4H7a4 4 0 00-4 4v2M10 10a4 4 0 100-8 4 4 0 000 8zM21 20v-2a4 4 0 00-3-3.9M16 2.1a4 4 0 010 7.8",
  trator: "M4 16a3 3 0 106 0 3 3 0 00-6 0zM15 17.5a2.5 2.5 0 105 0 2.5 2.5 0 00-5 0zM7 13V6h6l2 5h4a2 2 0 012 2v3M10 16h5M13 6v5",
  frasco: "M9 3h6M10 3v6L5 18a2 2 0 002 3h10a2 2 0 002-3l-5-9V3M7.5 14h9",
  relogio: "M12 7v5l3 2M12 21a9 9 0 100-18 9 9 0 000 18z",
  chave: "M14.7 6.3a4 4 0 00-5.4 5.2L3 17.8V21h3.2l6.3-6.3a4 4 0 005.2-5.4l-2.6 2.6-2.8-.8-.8-2.8z",
  chuva: "M7 15a4.5 4.5 0 01-.4-9A5.5 5.5 0 0117 7.5a3.8 3.8 0 01.5 7.5M8 18l-1 2M12 18l-1 2M16 18l-1 2",
  gota: "M12 3s6 6.5 6 11a6 6 0 01-12 0c0-4.5 6-11 6-11z",
  combustivel: "M3 21V5a2 2 0 012-2h7a2 2 0 012 2v16M3 21h11M6 8h5M14 10h2a2 2 0 012 2v5a1.5 1.5 0 003 0V9l-3-3",
  caixa: "M21 8l-9-5-9 5v8l9 5 9-5zM3 8l9 5 9-5M12 13v8",
  spray: "M8 8h5v13H8zM8 8V5h5v3M16 4h.01M19 3h.01M19 6h.01M16 7h.01M21 5h.01",
  dinheiro: "M3 7h18v10H3zM12 15a3 3 0 100-6 3 3 0 000 6zM6 10v4M18 10v4",
  entrada: "M12 3v12M7 10l5 5 5-5M4 21h16",
  cesto: "M4 10h16l-2 10H6zM8 10l4-6 4 6",
  venda: "M4 7h16l-1.5 11a2 2 0 01-2 1.7h-9a2 2 0 01-2-1.7zM9 7a3 3 0 016 0",
  caminhao: "M3 17V6h11v11M14 9h4l3 4v4h-2M3 17h2M9 17h6M7 19a2 2 0 100-4 2 2 0 000 4zM17 19a2 2 0 100-4 2 2 0 000 4z",
  lista: "M9 6h11M9 12h11M9 18h11M4 6h.01M4 12h.01M4 18h.01",
  grafico: "M4 20V10M10 20V4M16 20v-7M22 20H2",
  mais: "M12 5v14M5 12h14",
  busca: "M11 18a7 7 0 100-14 7 7 0 000 14zM21 21l-5-5",
  editar: "M4 20h4L19 9l-4-4L4 16zM14 6l4 4",
  lixo: "M4 7h16M10 11v6M14 11v6M5 7l1 13h12l1-13M9 7V4h6v3",
  fechar: "M6 6l12 12M18 6L6 18",
  menu: "M4 6h16M4 12h16M4 18h16",
  sync: "M4 4v5h5M20 20v-5h-5M5.5 15a7 7 0 0012.4 2M18.5 9A7 7 0 006.1 7",
  sino: "M6 8a6 6 0 0112 0c0 7 3 9 3 9H3s3-2 3-9M10.3 21a1.9 1.9 0 003.4 0",
  alerta: "M12 9v4M12 17h.01M10.3 3.9L2 18a2 2 0 001.7 3h16.6a2 2 0 001.7-3L13.7 3.9a2 2 0 00-3.4 0z",
  sair: "M15 17l5-5-5-5M20 12H9M12 21H5a2 2 0 01-2-2V5a2 2 0 012-2h7",
  nuvem: "M7 18a5 5 0 01-.5-10A6 6 0 0118 9a4.5 4.5 0 01-.5 9z",
  exportar: "M12 15V3M7 8l5-5 5 5M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4",
  importar: "M12 3v12M7 10l5 5 5-5M4 15v4a2 2 0 002 2h12a2 2 0 002-2v-4",
  solo: "M3 9h18M3 14h18M3 19h18M8 9V5M8 5c0-1.5 1-2.5 2.5-2.5M8 5c0-1.5-1-2.5-2.5-2.5M7 12h.01M14 12h.01M11 17h.01M18 17h.01",
  subiu: "M12 19V5M5 12l7-7 7 7",
  desceu: "M12 5v14M5 12l7 7 7-7",
  calendario: "M4 6a2 2 0 012-2h12a2 2 0 012 2v13a2 2 0 01-2 2H6a2 2 0 01-2-2zM4 10h16M8 2v4M16 2v4",
  camera: "M4 8a2 2 0 012-2h1.5l1.5-2h6l1.5 2H18a2 2 0 012 2v10a2 2 0 01-2 2H6a2 2 0 01-2-2zM12 17a4 4 0 100-8 4 4 0 000 8z",
  barras: "M4 5v14M7 5v14M10 5v14M14 5v14M16 5v14M20 5v14",
  check: "M5 12l5 5L20 7",
  esquerda: "M15 18l-6-6 6-6",
  direita: "M9 18l6-6-6-6",
  atividade: "M9 3h6v3H9zM9 4.5H6a1 1 0 00-1 1V20a1 1 0 001 1h12a1 1 0 001-1V5.5a1 1 0 00-1-1h-3M9 13l2 2 4-4",
  pasta: "M3 7a2 2 0 012-2h4l2 2h8a2 2 0 012 2v9a2 2 0 01-2 2H5a2 2 0 01-2-2z",
};

export function Icone({ nome, tamanho = 18, className }) {
  return (
    <svg width={tamanho} height={tamanho} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={1.9} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden="true">
      <path d={P[nome] ?? P.lista} />
    </svg>
  );
}

export function Stat({ rotulo, valor, sub, cor }) {
  return (
    <div className={`stat ${cor ?? ""}`}>
      <small>{rotulo}</small>
      <b title={String(valor)}>{valor}</b>
      {sub && <span>{sub}</span>}
    </div>
  );
}

export function Abas({ abas, atual, aoTrocar, className = "" }) {
  const caixa = useRef(null);

  // A roda do mouse (para cima/baixo) rola as abas para o lado quando não cabem.
  useEffect(() => {
    const el = caixa.current;
    if (!el) return;
    const rodar = (e) => {
      if (el.scrollWidth <= el.clientWidth || Math.abs(e.deltaX) > Math.abs(e.deltaY)) return;
      const noFim = e.deltaY > 0 ? el.scrollLeft + el.clientWidth >= el.scrollWidth - 1 : el.scrollLeft <= 0;
      if (noFim) return; // deixa a página rolar normalmente
      e.preventDefault();
      el.scrollLeft += e.deltaY;
    };
    el.addEventListener("wheel", rodar, { passive: false });
    return () => el.removeEventListener("wheel", rodar);
  }, []);

  // A aba aberta sempre fica à vista (não some cortada na beirada).
  useEffect(() => {
    const el = caixa.current;
    const ativa = el?.querySelector("button.ativa");
    if (!ativa) return;
    const esq = ativa.offsetLeft - el.offsetLeft;
    const dir = esq + ativa.offsetWidth;
    if (esq < el.scrollLeft) el.scrollLeft = esq - 8;
    else if (dir > el.scrollLeft + el.clientWidth) el.scrollLeft = dir - el.clientWidth + 8;
  }, [atual]);

  return (
    <div ref={caixa} className={`abas ${className}`} role="tablist">
      {abas.map(([id, rotulo]) => (
        <button key={id} role="tab" aria-selected={atual === id} className={atual === id ? "ativa" : ""} onClick={() => aoTrocar(id)}>
          {rotulo}
        </button>
      ))}
    </div>
  );
}

export function Modal({ titulo, aoFechar, children, rodape }) {
  useEffect(() => {
    const esc = (e) => e.key === "Escape" && aoFechar();
    window.addEventListener("keydown", esc);
    const overflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    return () => {
      window.removeEventListener("keydown", esc);
      document.body.style.overflow = overflow;
    };
  }, [aoFechar]);

  return (
    <div className="modal-fundo" onMouseDown={(e) => e.target === e.currentTarget && aoFechar()}>
      <div className="modal" role="dialog" aria-modal="true" aria-label={titulo}>
        <header>
          <h2>{titulo}</h2>
          <button className="btn icone" onClick={aoFechar} aria-label="Fechar"><Icone nome="fechar" /></button>
        </header>
        <div className="corpo">{children}</div>
        {rodape && <footer>{rodape}</footer>}
      </div>
    </div>
  );
}

export function SeletorPeriodo({ periodos, valor, aoMudar }) {
  return (
    <select className="entrada" style={{ width: "auto" }} value={valor} onChange={(e) => aoMudar(e.target.value)} aria-label="Período">
      {periodos.map(([v, r]) => <option key={v} value={v}>{r}</option>)}
    </select>
  );
}

/** Tabela simples de relatório. `colunas`: [{ rotulo, valor(linha), num }]. `aoClicar(linha)`: a linha toda abre. */
export function TabelaSimples({ colunas, linhas, rodape, vazio = "Nada para mostrar.", aoClicar }) {
  if (!linhas.length) return <div className="vazio">{vazio}</div>;
  return (
    <div className="tabela cartoes">
      <table>
        <thead><tr>{colunas.map((c) => <th key={c.rotulo} className={c.num ? "num" : ""}>{c.rotulo}</th>)}</tr></thead>
        <tbody>
          {linhas.map((l, i) => (
            <tr key={l.id ?? i} className={aoClicar ? "clicavel" : undefined} onClick={aoClicar ? () => aoClicar(l) : undefined}>
              {colunas.map((c) => <td key={c.rotulo} data-rotulo={c.rotulo} className={c.num ? "num" : ""}>{c.valor(l)}</td>)}
            </tr>
          ))}
        </tbody>
        {rodape && (
          <tfoot><tr>{colunas.map((c, i) => <td key={c.rotulo} className={c.num ? "num" : ""}>{rodape[i] ?? ""}</td>)}</tr></tfoot>
        )}
      </table>
    </div>
  );
}
