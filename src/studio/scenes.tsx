
export function Ring({ people, big, small, fill = 0 }: { people: { name: string; on?: boolean; now?: boolean }[]; big: string; small: string; fill?: number }) {
  const reach = 2 * Math.PI * 74;
  return <svg viewBox="0 -14 300 276" width="330" role="img" aria-label={big + " " + small}>
    <circle cx="150" cy="130" r="74" fill="var(--panel)" stroke="var(--accent)" strokeOpacity=".16" strokeWidth="13" />
    <circle cx="150" cy="130" r="74" fill="none" stroke="var(--accent)" strokeWidth="13" strokeLinecap="round" transform="rotate(-90 150 130)"
      strokeDasharray={reach} strokeDashoffset={reach * (1 - Math.min(1, fill))} opacity={fill ? 1 : 0} style={{ transition: "stroke-dashoffset .8s" }} />
    <text x="150" y="130" textAnchor="middle" fontSize={big.length > 9 ? 19 : 27} fontWeight="800" fill="var(--link)">{big}</text>
    <text x="150" y="151" textAnchor="middle" fontSize="12.5" fill="var(--muted)">{small}</text>
    {people.map((p, i) => {
      const a = (i / people.length) * 2 * Math.PI - Math.PI / 2;
      const x = 150 + Math.cos(a) * 112, y = 126 + Math.sin(a) * 102;
      return <g key={i} transform={"translate(" + x + " " + y + ")"}>
        {p.now && <circle className="pulse" r="25" fill="none" stroke="var(--spark)" strokeWidth="4" />}
        <circle r="19" fill={p.on ? "var(--accent)" : "var(--panel)"} stroke="var(--accent)" strokeWidth="2.5" strokeDasharray={p.on ? undefined : "5 4"} />
        <circle cy="-4" r="5.5" fill={p.on ? "var(--on)" : "var(--accent)"} opacity={p.on ? 1 : .35} /><path d="M-10 11c1-9 19-9 20 0" fill={p.on ? "var(--on)" : "var(--accent)"} opacity={p.on ? 1 : .35} />
        <text y={i ? 32 : -25} textAnchor="middle" fontSize="11" fontWeight="650" fill="var(--ink)">{p.name}</text>
      </g>;
    })}
  </svg>;
}
