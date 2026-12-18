const areas = ["Linguagens", "Ciências Humanas", "Ciências da Natureza", "Matemática", "Redação"];
export default function Home() {
  return <main style={{maxWidth:1050,margin:"48px auto",padding:24}}>
    <header style={{background:"#102544",color:"white",padding:32,borderRadius:24}}>
      <p style={{color:"#f2bd42",fontWeight:700,letterSpacing:2}}>SUA JORNADA COMEÇA AQUI</p>
      <h1 style={{fontSize:42,margin:"8px 0"}}>ENEM Evolution</h1>
      <p>Estude com estratégia, acompanhe sua evolução e avance uma lição por vez.</p>
      <small>Plataforma independente. Não oficial do Inep ou do Governo Federal.</small>
    </header>
    <section style={{marginTop:28}}>
      <h2>As cinco frentes da sua preparação</h2>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(170px,1fr))",gap:14}}>
      {areas.map((a,i)=><article key={a} style={{background:"white",padding:20,borderRadius:16,border:"1px solid #e4e9f1"}}>
        <div style={{fontSize:25}}>{["📚","🌎","🧪","📐","✍️"][i]}</div><h3>{a}</h3><p style={{color:"#617087",fontSize:14}}>Conteúdo, prática e acompanhamento.</p>
      </article>)}
      </div>
    </section>
    <p style={{marginTop:30,color:"#617087"}}>Etapa 1 — arquitetura e infraestrutura inicial.</p>
  </main>;
}
