import { useState } from "react";

import Crud from "../components/Crud";
import { Abas, Icone, Stat, TabelaSimples } from "../components/ui";
import { ESQUEMA, PROFUNDIDADES } from "../lib/esquema";
import { baixarCSV, data, nomeRef, numero } from "../lib/formato";
import {
  PARAMETROS, PRINCIPAIS, REFAZER_EM_MESES, historicoDoTalhao, interpretar, situacaoDosTalhoes, tendencia, valorDe,
} from "../lib/solo";

const PARAM = Object.fromEntries(PARAMETROS.map((p) => [p.chave, p]));
const NOME_PROF = Object.fromEntries(PROFUNDIDADES);

function Selo({ classe }) {
  if (!classe) return null;
  return <span className={`selo ${classe.cor}`}>{classe.rotulo}</span>;
}

/** Seta de como o item andou desde a análise anterior. */
function Seta({ t }) {
  if (!t) return <span className="sutil">—</span>;
  const [icone, cls, texto] = {
    melhorou: ["subiu", "positivo", "Melhorou"], piorou: ["desceu", "negativo", "Piorou"],
    subiu: ["subiu", "sutil", "Subiu"], desceu: ["desceu", "sutil", "Desceu"], igual: [null, "sutil", "Igual"],
  }[t.sentido];
  // Em "melhorou/piorou" a seta mostra se o número subiu ou desceu; a cor diz se foi bom.
  const nome = icone && (t.dif >= 0 ? "subiu" : "desceu");
  return <span className={cls} style={{ display: "inline-flex", alignItems: "center", gap: 3 }}>{nome && <Icone nome={nome} tamanho={13} />}{texto}</span>;
}

const fmt = (p, v) => (v == null ? "—" : `${numero(v, p.casas)}${p.unidade ? ` ${p.unidade}` : ""}`);

/**
 * Gráfico pequeno de um item ao longo das análises. A faixa verde clara é a
 * faixa "Bom" (ou "Baixo" no alumínio), para ver se o talhão está chegando lá.
 */
function MiniGrafico({ param, historico }) {
  const pontos = historico.map((a) => ({ a, v: valorDe(a, param.chave) })).filter((x) => x.v != null);
  const [foco, setFoco] = useState(null);
  if (!pontos.length) return null;

  const L = 300, A = 120, mx = 34, my = 14;
  const ultimo = pontos.at(-1).a;
  const limites = typeof param.limites === "function" ? param.limites(ultimo) : param.limites;
  const faixa = limites ? (param.inverso ? [0, limites[1]] : [limites[2], limites[3]]) : null;

  const valores = pontos.map((x) => x.v).concat(faixa ?? []);
  let min = Math.min(...valores), max = Math.max(...valores);
  if (max === min) { max += Math.abs(max) * 0.1 || 1; min -= Math.abs(min) * 0.1 || 1; }
  const folga = (max - min) * 0.12;
  min = Math.max(0, min - folga); max += folga;

  const tempos = pontos.map((x) => new Date(x.a.data).getTime());
  const t0 = Math.min(...tempos), t1 = Math.max(...tempos);
  const X = (t) => (t1 === t0 ? L / 2 : mx + ((t - t0) / (t1 - t0)) * (L - mx - 12));
  const Y = (v) => my + (1 - (v - min) / (max - min)) * (A - my * 2);
  const xy = pontos.map((x, i) => [X(tempos[i]), Y(x.v)]);
  const sel = foco ?? pontos.length - 1;
  const classe = interpretar(param, pontos[sel].a);

  return (
    <div className="cartao mini-grafico">
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "baseline", gap: 8 }}>
        <h2 style={{ margin: 0 }}>{param.rotulo}</h2>
        <Selo classe={classe} />
      </div>
      <div style={{ fontSize: 13, margin: "4px 0 6px" }}>
        <b>{fmt(param, pontos[sel].v)}</b> <span className="sutil">em {data(pontos[sel].a.data)}</span>
      </div>
      <svg viewBox={`0 0 ${L} ${A}`} width="100%" role="img" aria-label={`${param.rotulo} ao longo das análises`}
        onMouseLeave={() => setFoco(null)}>
        {faixa && (
          <rect x={mx} width={L - mx - 4} y={Y(Math.min(faixa[1], max))} height={Math.max(0, Y(Math.max(faixa[0], min)) - Y(Math.min(faixa[1], max)))}
            fill="var(--verde-pale)" />
        )}
        <line x1={mx} x2={L - 4} y1={A - my} y2={A - my} stroke="var(--linha)" />
        <text x={mx - 6} y={Y(max) + 4} textAnchor="end" fontSize="10" fill="var(--texto-2)">{numero(max, param.casas)}</text>
        <text x={mx - 6} y={Y(min) + 4} textAnchor="end" fontSize="10" fill="var(--texto-2)">{numero(min, param.casas)}</text>
        {xy.length > 1 && (
          <polyline points={xy.map((p) => p.join(",")).join(" ")} fill="none" stroke="var(--verde)" strokeWidth="2" strokeLinejoin="round" />
        )}
        {foco != null && <line x1={xy[foco][0]} x2={xy[foco][0]} y1={my} y2={A - my} stroke="var(--linha)" strokeDasharray="3 3" />}
        {xy.map(([x, y], i) => (
          <g key={pontos[i].a.id} onMouseEnter={() => setFoco(i)} onClick={() => setFoco(i)} style={{ cursor: "pointer" }}>
            <circle cx={x} cy={y} r="14" fill="transparent" />
            <circle cx={x} cy={y} r={i === sel ? 5 : 4} fill="var(--verde)" stroke="var(--cartao)" strokeWidth="2" />
          </g>
        ))}
      </svg>
      {faixa && <small className="sutil">Faixa clara = {param.inverso ? "baixo (bom)" : "faixa boa"}</small>}
    </div>
  );
}

function Evolucao({ dados, talhaoId, setTalhaoId }) {
  const [prof, setProf] = useState("0-20");
  const talhoes = [...dados.talhoes].sort(ESQUEMA.talhoes.ordem);
  const historico = talhaoId ? historicoDoTalhao(dados, talhaoId, prof) : [];
  const profsComDado = new Set((dados.analises_solo ?? []).filter((a) => a.talhao_id === talhaoId).map((a) => a.profundidade ?? "0-20"));
  const params = PARAMETROS.filter((p) => historico.some((a) => valorDe(a, p.chave) != null));
  const ultima = historico.at(-1), anterior = historico.at(-2);
  const talhao = dados.talhoes.find((t) => t.id === talhaoId);

  const exportar = () => {
    baixarCSV(`evolucao-solo-${talhao?.nome ?? "talhao"}-${prof}.csv`, [
      ["Item", "Unidade", ...historico.map((a) => data(a.data)), "Leitura da última"],
      ...params.map((p) => [p.rotulo, p.unidade, ...historico.map((a) => valorDe(a, p.chave) ?? ""), interpretar(p, ultima)?.rotulo ?? ""]),
    ]);
  };

  return (
    <>
      <div className="barra">
        <select className="entrada" style={{ width: "auto" }} value={talhaoId ?? ""} onChange={(e) => setTalhaoId(e.target.value || null)} aria-label="Talhão">
          <option value="">— escolha o talhão —</option>
          {talhoes.map((t) => <option key={t.id} value={t.id}>{t.nome}{t.fazenda_id ? ` · ${nomeRef(dados, "fazendas", t.fazenda_id)}` : ""}</option>)}
        </select>
        <select className="entrada" style={{ width: "auto" }} value={prof} onChange={(e) => setProf(e.target.value)} aria-label="Profundidade">
          {PROFUNDIDADES.map(([v, r]) => <option key={v} value={v}>{r} cm{profsComDado.has(v) ? "" : " (sem análise)"}</option>)}
        </select>
        <span className="espaco" />
        <button className="btn" onClick={exportar} disabled={!historico.length}><Icone nome="exportar" /> Planilha</button>
      </div>

      {!talhaoId ? <div className="cartao vazio">Escolha um talhão para ver como o solo dele evoluiu.</div>
        : !historico.length ? <div className="cartao vazio">Nenhuma análise deste talhão na camada {NOME_PROF[prof]} cm. Lance na aba Laudos.</div>
          : (
            <>
              <div className="grade">
                <Stat rotulo="Análises nesta camada" valor={historico.length} sub={`de ${data(historico[0].data)} a ${data(ultima.data)}`} />
                <Stat rotulo="V% atual" valor={ultima.v != null ? `${numero(ultima.v, 0)}%` : "—"}
                  sub={anterior?.v != null ? `antes ${numero(anterior.v, 0)}%` : ultima.v_meta ? `meta ${numero(ultima.v_meta, 0)}%` : undefined} />
                <Stat rotulo="Calcário indicado" valor={ultima.necessidade_calcario != null ? `${numero(ultima.necessidade_calcario, 2)} t/ha` : "—"}
                  cor={ultima.necessidade_calcario > 0 ? "laranja" : "cinza"}
                  sub={ultima.necessidade_calcario != null && talhao?.area_ha ? `≈ ${numero(ultima.necessidade_calcario * talhao.area_ha, 1)} t no talhão (${numero(talhao.area_ha)} ha)` : undefined} />
              </div>

              <div className="grade-graficos">
                {PRINCIPAIS.filter((c) => params.some((p) => p.chave === c)).map((c) => (
                  <MiniGrafico key={c} param={PARAM[c]} historico={historico} />
                ))}
              </div>

              <div className="cartao">
                <h2>Todos os itens, análise por análise</h2>
                <p className="descricao">
                  As faixas são as gerais (5ª Aproximação / Embrapa); o fósforo considera a argila. A seta compara com a
                  análise anterior: verde é chegar mais perto da faixa boa. Confirme a recomendação com o agrônomo.
                </p>
                <TabelaSimples
                  linhas={params.map((p) => ({ ...p, id: p.chave }))}
                  colunas={[
                    { rotulo: "Item", valor: (p) => <>{p.rotulo}{p.unidade && <small className="sutil"> {p.unidade}</small>}</> },
                    ...historico.map((a) => ({ rotulo: data(a.data), num: true, valor: (p) => numero(valorDe(a, p.chave), p.casas) })),
                    { rotulo: "Leitura", valor: (p) => <Selo classe={interpretar(p, ultima)} /> },
                    ...(anterior ? [{ rotulo: "Desde a anterior", valor: (p) => <Seta t={tendencia(p, ultima, anterior)} /> }] : []),
                  ]}
                />
              </div>

              {historico.some((a) => a.recomendacao || a.observacao) && (
                <div className="cartao">
                  <h2>Recomendações</h2>
                  {[...historico].reverse().filter((a) => a.recomendacao || a.observacao).map((a) => (
                    <div key={a.id} style={{ marginBottom: 12 }}>
                      <b>{data(a.data)}</b>{a.laboratorio && <span className="sutil"> · {a.laboratorio}</span>}
                      {a.recomendacao && <p style={{ margin: "4px 0", whiteSpace: "pre-wrap" }}>{a.recomendacao}</p>}
                      {a.observacao && <p className="sutil" style={{ margin: "4px 0", whiteSpace: "pre-wrap" }}>{a.observacao}</p>}
                    </div>
                  ))}
                </div>
              )}
            </>
          )}
    </>
  );
}

function Situacao({ dados, verTalhao }) {
  // Primeiro os que têm análise (os mais antigos no topo, para refazer), depois os sem nenhuma.
  const lista = situacaoDosTalhoes(dados).sort((a, b) => Number(!a.ultima) - Number(!b.ultima)
    || (b.meses ?? 0) - (a.meses ?? 0) || a.talhao.nome.localeCompare(b.talhao.nome, "pt-BR", { numeric: true }));
  const semAnalise = lista.filter((x) => !x.ultima).length;
  const vencidas = lista.filter((x) => x.ultima && x.vencida).length;
  const celula = (chave) => (x) => {
    if (!x.ultima) return "—";
    const p = PARAM[chave];
    const v = valorDe(x.ultima, chave);
    if (v == null) return "—";
    const c = interpretar(p, x.ultima);
    const t = x.anterior ? tendencia(p, x.ultima, x.anterior) : null;
    return (
      <span title={c?.rotulo} style={{ display: "inline-flex", alignItems: "center", gap: 4 }}>
        {c && <i className={`ponto-solo ${c.cor}`} />}{numero(v, p.casas)}
        {t && ["melhorou", "piorou"].includes(t.sentido) && <Icone nome={t.dif >= 0 ? "subiu" : "desceu"} tamanho={12} className={t.sentido === "melhorou" ? "positivo" : "negativo"} />}
      </span>
    );
  };
  return (
    <>
      <div className="grade">
        <Stat rotulo="Talhões com análise" valor={`${lista.length - semAnalise} de ${lista.length}`} />
        <Stat rotulo="Sem nenhuma análise" valor={semAnalise} cor={semAnalise ? "laranja" : "cinza"} />
        <Stat rotulo={`Análise com mais de ${REFAZER_EM_MESES / 12} anos`} valor={vencidas} cor={vencidas ? "laranja" : "cinza"} />
      </div>
      <div className="cartao">
        <p className="descricao">
          Última análise de cada talhão na camada 0–20 cm. O ponto colorido é a leitura (vermelho baixo, amarelo médio, verde bom)
          e a seta mostra se melhorou ou piorou desde a anterior. Toque no talhão para ver a evolução completa.
        </p>
        <TabelaSimples
          vazio="Cadastre os talhões em Lavoura e talhões."
          linhas={lista.map((x) => ({ ...x, id: x.talhao.id }))}
          colunas={[
            { rotulo: "Talhão", valor: (x) => <button className="link" onClick={() => verTalhao(x.talhao.id)}>{x.talhao.nome}</button> },
            { rotulo: "Cultura", valor: (x) => nomeRef(dados, "culturas", x.talhao.cultura_id) },
            { rotulo: "Última análise", valor: (x) => (x.ultima
              ? <>{data(x.ultima.data)} {x.vencida && <span className="selo atencao">Refazer</span>}</>
              : <span className="selo neutro">Sem análise</span>) },
            { rotulo: "pH", num: true, valor: (x) => (x.ultima?.ph_cacl2 != null ? celula("ph_cacl2")(x) : celula("ph_agua")(x)) },
            { rotulo: "V%", num: true, valor: celula("v") },
            { rotulo: "MO", num: true, valor: celula("mo") },
            { rotulo: "P", num: true, valor: celula("p") },
            { rotulo: "K", num: true, valor: celula("k") },
            { rotulo: "Ca", num: true, valor: celula("ca") },
            { rotulo: "Mg", num: true, valor: celula("mg") },
            { rotulo: "Calcário", num: true, valor: (x) => (x.ultima?.necessidade_calcario != null ? `${numero(x.ultima.necessidade_calcario, 2)} t/ha` : "—") },
            { rotulo: "Nº", num: true, valor: (x) => x.total || "—" },
          ]}
        />
      </div>
    </>
  );
}

export default function Solo(props) {
  const [aba, setAba] = useState("situacao");
  const [talhaoId, setTalhaoId] = useState(null);
  const verTalhao = (id) => { setTalhaoId(id); setAba("evolucao"); window.scrollTo(0, 0); };
  return (
    <>
      <Abas atual={aba} aoTrocar={setAba} abas={[
        ["situacao", "Situação dos talhões"],
        ["evolucao", "Evolução por talhão"],
        ["laudos", "Laudos (lançar análise)"],
      ]} />
      {aba === "situacao" && <Situacao dados={props.dados} verTalhao={verTalhao} />}
      {aba === "evolucao" && <Evolucao dados={props.dados} talhaoId={talhaoId} setTalhaoId={setTalhaoId} />}
      {aba === "laudos" && <Crud colecao="analises_solo" periodoInicial="tudo" {...props} />}
    </>
  );
}
