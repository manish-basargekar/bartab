import { loadFont } from "@remotion/fonts";
import { staticFile } from "remotion";

// "Developer mono": near-black, white type, grey for secondary text. The only colour in the film is the
// websites' own. Type is Allo (Josh Puckett, OFL), at its sharpest roundness.
loadFont({ family: "Allo", url: staticFile("fonts/AlloVariable.woff2"), weight: "100 900" });

export const FONT = '"Allo", -apple-system, BlinkMacSystemFont, sans-serif, "Apple Color Emoji"';
export const SHARP = '"ROND" 0';
export const C = {
  stage: "#0A0A0A",
  ink: "#FAFAFA", // primary type and icons
  dim: "#A1A1A1", // secondary type
  line: "rgba(255,255,255,.10)",
  panel: "#141414",
  raised: "#222222",
};
