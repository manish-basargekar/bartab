import React from "react";
import { Img, interpolate, staticFile } from "remotion";
import { C } from "../theme";

/** The popover Bartab draws: rounded panel with an arrow pointing at its icon, holding a real capture. */
export const Popover: React.FC<{
  x: number; // icon centre on the screen
  top: number;
  w: number;
  h: number;
  t: number; // 0 closed → 1 open
  shot: string; // a capture in public/sites
}> = ({ x, top, w, h, t, shot }) => {
  const left = Math.min(x - w / 2, 1920 - 10 - w);
  return (
    <div
      style={{
        position: "absolute",
        left,
        top,
        width: w,
        height: h,
        opacity: t,
        transformOrigin: `${x - left}px 0px`,
        scale: interpolate(t, [0, 1], [0.94, 1]),
        translate: `0px ${interpolate(t, [0, 1], [-8, 0])}px`,
      }}
    >
      <svg width="26" height="12" style={{ position: "absolute", left: x - left - 13, top: -11 }}>
        <path d="M0 12 C6 12 9 1 13 1 C17 1 20 12 26 12 Z" fill="#000" />
      </svg>
      <div
        style={{
          width: "100%",
          height: "100%",
          borderRadius: 14,
          overflow: "hidden",
          background: "#000",
          boxShadow: `0 0 0 1px rgba(255,255,255,.24), 0 18px 50px rgba(0,0,0,.6), 0 4px 12px rgba(0,0,0,.4)`,
        }}
      >
        <Img src={staticFile(`sites/${shot}`)} style={{ display: "block", width: w, height: h }} />
      </div>
    </div>
  );
};

export { C };
