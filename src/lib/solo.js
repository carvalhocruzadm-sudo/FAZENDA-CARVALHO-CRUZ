/**
 * Análise de solo: o que cada número do laudo quer dizer e como ele mudou de
 * uma análise para a outra no mesmo talhão.
 *
 * As faixas são as gerais usadas no Brasil (5ª Aproximação / Embrapa), com
 * fósforo conforme a argila. Servem para enxergar a evolução — a
 * recomendação de adubação e calagem continua sendo do agrônomo.
 */

const num = (v) => (v == null || v === "" ? null : Number(v));

export const CLASSES = ["Muito baixo", "Baixo", "Médio", "Bom", "Alto"];

/** Cor do selo de cada classe. `inverso`: quanto mais, pior (alumínio). */
function corDaClasse(i, inverso) {
  const normal = ["ruim", "ruim", "atencao", "ok", "ok"];
  const invertido = ["ok", "ok", "atencao", "ruim", "ruim"];
  return (inverso ? invertido : normal)[i];
}

/** Fósforo (Mehlich-1, mg/dm³): os limites mudam com a argila. */
function limitesFosforo(argila) {
  const a = num(argila);
  if (a == null) return [6.6, 12, 20, 30];
  if (a > 60) return [2.7, 5.4, 8, 12];
  if (a > 35) return [4, 8, 12, 18];
  if (a > 15) return [6.6, 12, 20, 30];
  return [10, 20, 30, 45];
}

/**
 * Os itens que entram na evolução, na ordem em que aparecem.
 * `limites`: 4 cortes que separam as 5 classes (até o 1º = muito baixo…).
 * `rotulos`: nomes próprios das classes quando os genéricos não servem.
 */
export const PARAMETROS = [
  { chave: "ph_cacl2", rotulo: "pH (CaCl₂)", unidade: "", casas: 1, limites: [4.3, 5.0, 5.5, 6.0],
    rotulos: ["Acidez muito alta", "Acidez alta", "Acidez média", "Bom", "Acidez baixa"] },
  { chave: "ph_agua", rotulo: "pH (água)", unidade: "", casas: 1, limites: [4.5, 5.0, 5.5, 6.5],
    rotulos: ["Acidez muito alta", "Acidez alta", "Acidez média", "Bom", "Alcalino"] },
  { chave: "mo", rotulo: "Matéria orgânica", unidade: "g/dm³", casas: 1, limites: [7, 20, 40, 70] },
  { chave: "p", rotulo: "Fósforo (P)", unidade: "mg/dm³", casas: 1, limites: (a) => limitesFosforo(a.argila) },
  { chave: "k", rotulo: "Potássio (K)", unidade: "cmolc/dm³", casas: 2, limites: [0.04, 0.1, 0.18, 0.31] },
  { chave: "ca", rotulo: "Cálcio (Ca)", unidade: "cmolc/dm³", casas: 2, limites: [0.4, 1.2, 2.4, 4] },
  { chave: "mg", rotulo: "Magnésio (Mg)", unidade: "cmolc/dm³", casas: 2, limites: [0.15, 0.45, 0.9, 1.5] },
  { chave: "al", rotulo: "Alumínio (Al)", unidade: "cmolc/dm³", casas: 2, limites: [0.2, 0.5, 1, 2], inverso: true,
    rotulos: ["Muito baixo", "Baixo", "Médio", "Alto", "Muito alto"] },
  { chave: "h_al", rotulo: "Acidez potencial (H+Al)", unidade: "cmolc/dm³", casas: 2 },
  { chave: "sb", rotulo: "Soma de bases (SB)", unidade: "cmolc/dm³", casas: 2, limites: [0.6, 1.8, 3.6, 6] },
  { chave: "ctc", rotulo: "CTC a pH 7 (T)", unidade: "cmolc/dm³", casas: 2, limites: [1.6, 4.3, 8.6, 15] },
  { chave: "v", rotulo: "Saturação por bases (V%)", unidade: "%", casas: 0, limites: [20, 40, 60, 80] },
  { chave: "m", rotulo: "Saturação por alumínio (m%)", unidade: "%", casas: 0, limites: [15, 30, 50, 75], inverso: true,
    rotulos: ["Muito baixo", "Baixo", "Médio", "Alto", "Muito alto"] },
  { chave: "ca_mg", rotulo: "Relação Ca/Mg", unidade: "", casas: 1, limites: [1, 2, 3, 5],
    rotulos: ["Muito baixa", "Baixa", "Boa", "Boa", "Alta"], cores: ["ruim", "atencao", "ok", "ok", "atencao"] },
  { chave: "s", rotulo: "Enxofre (S)", unidade: "mg/dm³", casas: 1, limites: [2.5, 5, 10, 15] },
  { chave: "b", rotulo: "Boro (B)", unidade: "mg/dm³", casas: 2, limites: [0.15, 0.35, 0.6, 0.9] },
  { chave: "cu", rotulo: "Cobre (Cu)", unidade: "mg/dm³", casas: 2, limites: [0.3, 0.7, 1.2, 1.8] },
  { chave: "fe", rotulo: "Ferro (Fe)", unidade: "mg/dm³", casas: 1, limites: [8, 18, 30, 45] },
  { chave: "mn", rotulo: "Manganês (Mn)", unidade: "mg/dm³", casas: 1, limites: [2, 5, 8, 12] },
  { chave: "zn", rotulo: "Zinco (Zn)", unidade: "mg/dm³", casas: 2, limites: [0.4, 0.9, 1.5, 2.2] },
  { chave: "argila", rotulo: "Argila", unidade: "%", casas: 0 },
];

/** Os mais importantes, que ganham gráfico na tela de evolução. */
export const PRINCIPAIS = ["v", "ph_cacl2", "ph_agua", "mo", "p", "k", "ca", "mg", "m"];

/** Valor de um item numa análise (a relação Ca/Mg é conta). */
export function valorDe(analise, chave) {
  if (chave === "ca_mg") {
    const ca = num(analise.ca), mg = num(analise.mg);
    return ca != null && mg ? ca / mg : null;
  }
  return num(analise[chave]);
}

/** Classe de um valor: { indice, rotulo, cor } ou null quando não tem faixa. */
export function interpretar(param, analise) {
  const v = valorDe(analise, param.chave);
  const limites = typeof param.limites === "function" ? param.limites(analise) : param.limites;
  if (v == null || !limites) return null;
  let i = limites.findIndex((l) => v <= l);
  if (i === -1) i = 4;
  return {
    indice: i,
    rotulo: (param.rotulos ?? CLASSES)[i],
    cor: param.cores?.[i] ?? corDaClasse(i, param.inverso),
  };
}

/**
 * Como o item andou da análise anterior para esta: "melhorou", "piorou" ou
 * "igual". Melhorar é ir para perto da faixa boa — subir o alumínio é piorar,
 * e passar de "alto" também não é ganho.
 */
export function tendencia(param, atual, anterior) {
  const a = valorDe(atual, param.chave), b = valorDe(anterior, param.chave);
  if (a == null || b == null) return null;
  const dif = a - b;
  const base = Math.max(Math.abs(b), 0.01);
  if (Math.abs(dif) / base < 0.05) return { sentido: "igual", dif };
  if (!param.limites) return { sentido: dif > 0 ? "subiu" : "desceu", dif };
  const ca = interpretar(param, atual), cb = interpretar(param, anterior);
  // Distância até a faixa "Bom" (índice 3), ou até "Muito baixo" nos inversos.
  const alvo = param.inverso ? 0 : 3;
  const dA = Math.abs(ca.indice - alvo), dB = Math.abs(cb.indice - alvo);
  if (dA !== dB) return { sentido: dA < dB ? "melhorou" : "piorou", dif };
  // Mesma faixa: subir é bom até a faixa boa; nos inversos, descer é bom.
  const bom = param.inverso ? dif < 0 : ca.indice < 4 ? dif > 0 : dif < 0;
  return { sentido: bom ? "melhorou" : "piorou", dif };
}

/** Análises de um talhão numa profundidade, da mais antiga para a mais nova. */
export function historicoDoTalhao(dados, talhaoId, profundidade) {
  return (dados.analises_solo ?? [])
    .filter((a) => a.talhao_id === talhaoId && (!profundidade || (a.profundidade ?? "0-20") === profundidade))
    .sort((a, b) => String(a.data ?? "").localeCompare(String(b.data ?? "")));
}

/** Meses entre uma data ISO e hoje. */
export function mesesDesde(iso) {
  if (!iso) return null;
  const [a, m] = String(iso).split("-").map(Number);
  const h = new Date();
  return (h.getFullYear() - a) * 12 + (h.getMonth() + 1 - m);
}

/** A cada quantos meses é bom refazer a análise. */
export const REFAZER_EM_MESES = 24;

/** Uma linha por talhão ativo com a última análise da camada 0-20 (ou a que tiver). */
export function situacaoDosTalhoes(dados) {
  return dados.talhoes
    .filter((t) => t.ativo !== false)
    .map((t) => {
      const todas = historicoDoTalhao(dados, t.id);
      const superficie = todas.filter((a) => (a.profundidade ?? "0-20") === "0-20");
      const lista = superficie.length ? superficie : todas;
      const ultima = lista.at(-1) ?? null;
      const anterior = lista.at(-2) ?? null;
      const meses = mesesDesde(ultima?.data);
      return { talhao: t, ultima, anterior, total: todas.length, meses, vencida: meses == null || meses >= REFAZER_EM_MESES };
    });
}
