import type { Address } from "viem";
import { HandCoins } from "lucide-react";
import { KiteRing81f4Abi, KiteRing81f4Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { G, P, T, day, gd, left, many, same, who, type Act, type Ctx, type Product, type View } from "../studio/kit";
import { Ring } from "../studio/scenes";

const address = KiteRing81f4Address[chain.id];
const load = (user: Address) => publicClient.readContract({ address: address!, abi: KiteRing81f4Abi, functionName: "look", args: [user], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const sample: Data = { time: T, share: G(200), seats: 5n, period: 604800n, turn: 2n, due: T + 190000n, pot: G(600), mine: true,
  people: [1, 2, 3, 4, 5].map((n) => ({ who: P(n), paid: n < 4, deposit: true })) };

function view({ d, me, boss, now }: Ctx<Data>): View {
  const seats = Number(d.seats), turn = Number(d.turn), running = turn > 0 && turn <= seats, over = seats > 0 && turn > seats;
  const next = d.people[turn - 1], mine = d.people.find((p) => same(p.who, me));
  const allIn = d.people.every((p) => p.paid), late = now >= Number(d.due);
  const open: Act = { label: "Open the ring", done: "Your ring is open", method: "openRing", say: "Everyone will pay the same share.",
    fields: [{ key: "share", label: "Share each turn (G$)", kind: "gd", hint: "200" }, { key: "seats", label: "How many people", kind: "pick", start: "5", options: [3, 4, 5, 6, 8, 10, 12].map((n) => [String(n), n + " people"]) },
      { key: "days", label: "How often", kind: "pick", start: "7", options: [["1", "Every day"], ["7", "Every week"], ["30", "Every month"]] }],
    args: (f) => [f.gd("share"), f.int("seats"), f.int("days")] };
  const scene = <Ring big={d.seats ? gd(running ? d.pot : d.share * d.seats) : "Ajo"} small={running ? "in the pot now" : over ? "went round" : d.seats ? "each full pot" : "no ring yet"}
    fill={running ? d.people.filter((p) => p.paid).length / seats : over ? 1 : 0}
    people={Array.from({ length: seats || 5 }, (_, i) => ({ name: d.people[i] ? who(d.people[i].who, me).slice(0, 6) : "open", on: Boolean(d.people[i]) && (!running || d.people[i].paid), now: running && i === turn - 1 }))} />;
  return {
    scene, stats: [["Share", gd(d.share)], ["Seats", d.people.length + " of " + (seats || "?")], running ? ["Turn ends in", left(d.due, now)] : ["Turn", over ? "Finished" : "Not started"]],
    title: !seats ? "Open the ring" : over ? "The ring is complete" : !running ? (d.mine ? "Waiting for friends" : "Take a seat") : late || allIn ? "Time to pay out" : mine && !mine.paid ? "Your share is due" : "You’re all paid up",
    text: !seats ? (boss ? "Set the share and the number of people, then send the link." : "The organiser hasn’t opened a ring yet.") : over ? "Everyone has had a turn, and unused deposits went back to their owners."
      : !running ? "The first turn starts by itself when the last seat is taken. Joining costs one share as a deposit." : "Turn " + turn + " of " + seats + ". " + who(next.who, me) + (same(next.who, me) ? " collect" : " collects") + " this pot.",
    acts: [!seats && boss && open, over && boss && { ...open, label: "Start a new ring" },
      seats > 0 && !turn && !d.mine && { label: "Join the ring", done: "You’re in the ring", method: "join", spend: d.share, say: "One share stays here as your deposit." },
      !turn && d.mine && { label: "Leave the ring", done: "You left, deposit returned", method: "leave" },
      running && Boolean(mine) && !mine!.paid && { label: "Pay my share", done: "Share paid", method: "payShare", spend: d.share },
      running && (late || allIn) && { label: "Pay out this turn", done: "Pot paid out", method: "closeTurn", say: late && !allIn ? "Time is up, so deposits cover whoever hasn’t paid." : "Everyone has paid." }],
    list: seats ? { title: "The order", empty: "No one has joined yet. Be the first.", cards: d.people.map((p, i) => ({ id: p.who, title: i + 1 + ". " + who(p.who, me), note: over ? "Done" : p.deposit ? "Deposit in place" : "Deposit used",
      tag: i < turn - 1 ? "Collected" : running && i === turn - 1 ? "Collects now" : running ? (p.paid ? "Paid" : "Not paid yet") : "Ready", tone: running && !p.paid ? "warn" : "good" })) } : undefined,
  };
}

export const product: Product<Data> = { address, abi: KiteRing81f4Abi, icon: HandCoins, load, sample, view,
  layout: [["circle",["scene","stats"]],["mat",["picture","words"]],["turn",["next","extra","list","how"]]],
  how: [
  "The organiser sets the share, the number of seats and the days per turn.",
  "You join with one share as a safety deposit.",
  "Every turn, everyone pays one share and the next person in the ring collects.",
  "Miss a turn and your deposit pays for you. Miss again and that pot comes up short, so save with people you know.",
  "When the ring is finished, unused deposits go back."
] };
