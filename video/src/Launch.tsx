import React from "react";
import { AbsoluteFill, Sequence, interpolate, staticFile, useCurrentFrame } from "remotion";
import { Audio } from "@remotion/media";
import { MacScreen } from "./parts/Mac";
import { FLY, ICON, T, kf, rise } from "./timeline";
import { C, FONT, SHARP } from "./theme";

const INK = C.ink;
const SANS = FONT;

/**
 * The camera: which point of the screen sits in the middle of the frame, how close, and how tilted.
 * Wide on the browser windows, follows them up into the menu bar, presses into the close-up
 * (like the reference), pulls back as each panel drops, then backs right off the Mac.
 */
const camera = (f: number) => {
  const at = [0, 50, 122, 180, 190, 228, 290, 326, T.outro, T.outro + 22];
  return {
    fx: kf(f, at, [960, 970, 1380, ICON.chat + 8, ICON.chat, ICON.chat, ICON.chat, ICON.music, ICON.music, 960]),
    fy: kf(f, at, [540, 540, 170, 18, 18, 364, 364, 314, 314, 560]),
    s: kf(f, at, [0.84, 0.86, 1.5, 3.4, 3.25, 1.3, 1.33, 1.45, 1.5, 0.62]),
    rx: kf(f, at, [6, 6, 10, 24, 21, 7, 6, 7, 6, 0]),
    ry: kf(f, at, [-4, -4, -9, -20, -17, -7, -6, -7, -6, 0]),
  };
};

const EndCard: React.FC<{ f: number }> = ({ f }) => {
  const s = T.endCard;
  const bg = rise(f, s - 6, 14);
  const line = (i: number): React.CSSProperties => {
    const t = rise(f, s + 4 + i * 4, 14);
    return { opacity: t, translate: `0px ${interpolate(t, [0, 1], [26, 0])}px` };
  };
  if (bg <= 0) return null;
  return (
    <AbsoluteFill style={{ background: C.stage, opacity: bg, justifyContent: "center", alignItems: "center", fontFamily: SANS, color: INK }}>
      <div style={{ display: "flex", flexDirection: "column", alignItems: "center" }}>
        {/* the Bartab icon redrawn in mono: a little window with a menu-bar strip */}
        <svg width="180" height="180" viewBox="0 0 40 40" style={{ ...line(0), scale: interpolate(rise(f, s + 4, 16), [0, 1], [0.86, 1]) }}>
          <rect width="40" height="40" rx="9" fill={C.ink} />
          <rect x="9" y="10" width="22" height="20" rx="3" fill={C.stage} />
          <rect x="9" y="10" width="22" height="5" rx="2" fill={C.ink} opacity=".45" />
        </svg>
        <div style={{ marginTop: 30, fontSize: 150, fontWeight: 800, letterSpacing: "-.05em", lineHeight: 1, ...line(1) }}>Bartab</div>
        <div style={{ marginTop: 22, fontSize: 52, fontWeight: 500, letterSpacing: "-.02em", color: C.dim, ...line(2) }}>Any website, one click away.</div>
        <div style={{ marginTop: 56, fontSize: 34, fontWeight: 600, ...line(3) }}>
          <span style={{ color: C.dim }}>bartab.madebymanish.com</span>
        </div>
      </div>
    </AbsoluteFill>
  );
};

const Sfx: React.FC<{ at: number; src: string; volume?: number }> = ({ at, src, volume = 1 }) => (
  <Sequence from={at} layout="none">
    <Audio src={staticFile(src)} volume={volume} />
  </Sequence>
);

export const Launch: React.FC = () => {
  const f = useCurrentFrame();
  const c = camera(f);
  return (
    <AbsoluteFill style={{ background: "radial-gradient(ellipse at 60% 20%, #1c1c1c 0%, #0A0A0A 70%)", overflow: "hidden", fontFamily: SANS, fontVariationSettings: SHARP }}>
      {/* The screen is laid out already enlarged (zoom) rather than drawn small and scaled up by the
          3D transform, which Chrome would rasterise at 1× and stretch: this keeps close-ups sharp. */}
      <div
        style={{
          position: "absolute",
          left: 0,
          top: 0,
          width: 1920 * c.s,
          height: 1080 * c.s,
          transformOrigin: `${c.fx * c.s}px ${c.fy * c.s}px`,
          transform: `translate(${960 - c.fx * c.s}px, ${540 - c.fy * c.s}px) perspective(2000px) rotateX(${c.rx}deg) rotateY(${c.ry}deg)`,
        }}
      >
        <div style={{ zoom: c.s }}>
          <MacScreen f={f} />
        </div>
      </div>


      <EndCard f={f} />

      {[T.flyWiki, T.flyChat, T.flyMusic].map((at) => (
        <React.Fragment key={at}>
          <Sfx at={at} src="whoosh.wav" volume={0.22} />
          <Sfx at={at + FLY - 2} src="click.wav" volume={0.35} />
        </React.Fragment>
      ))}
      <Sfx at={T.clickChat} src="click.wav" volume={0.7} />
      <Sfx at={T.key1} src="click.wav" volume={0.25} />
      <Sfx at={T.key2} src="click.wav" volume={0.25} />
      <Sfx at={T.send} src="click.wav" volume={0.5} />
      <Sfx at={T.clickMusic} src="click.wav" volume={0.7} />
      <Sfx at={T.outro} src="whoosh.wav" volume={0.3} />
    </AbsoluteFill>
  );
};
