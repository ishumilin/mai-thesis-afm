(* ========================================================================== *)
(* AFM Cantilever Elasticity Analysis Script                                  *)
(* ========================================================================== *)
(* Description:                                                               *)
(*   Imports ANSYS simulation results and generates informative plots         *)
(*   to analyze the "Elastic Fixing Coefficient" and base stiffness effects.  *)
(*                                                                            *)
(* Usage:                                                                     *)
(*   1. Open Mathematica.                                                     *)
(*   2. Open this file.                                                       *)
(*   3. Run all cells (Shift+Enter).                                          *)
(*   Ensure 'simulation_results.txt' is in ../ relative to this script.       *)
(* ========================================================================== *)

(* 1. Set Directory and Import Data *)
SetDirectory[NotebookDirectory[]];
(* Assuming script is in scripts/ and data is in root *)
filePath = "../simulation_results.txt"; 

If[!FileExistsQ[filePath],
    (* Try current directory if not found in parent *)
    filePath = "simulation_results.txt";
    If[!FileExistsQ[filePath],
        Print["Error: Results file not found at: ", filePath];
        Abort[];
    ];
];

(* Import Table (Skip Header) *)
dataRaw = Import[filePath, "Table", "HeaderLines" -> 1];

(* Filter out any malformed rows *)
data = Select[dataRaw, Length[#] >= 8 &];

(* Columns indices: 1:Eb, 2:Width, 3:Height, 4:Uz, 5:MrootY, 6:thetaRoot, 7:kTheta, 8:SvmMax *)

(* Parameters *)
Ec = 1.0*^11; (* Cantilever Modulus, Pa *)
Lc = 5.0;      (* Cantilever Length *)

(* ========================================================================== *)
(* PLOT 1: Rotational Stiffness (kTheta) vs Base Modulus (Eb)                 *)
(* ========================================================================== *)

(* Group data by Geometry (W, H) - Columns 2 and 3 *)
groupedData = GatherBy[data, {#[[2]], #[[3]]} &];

plot1Data = Table[
    (* For each group, extract {Eb, kTheta} -> {Col 1, Col 7} *)
    pts = Map[{#[[1]], #[[7]]} &, group];
    
    (* Create legend label from the first element of the group *)
    wVal = group[[1, 2]];
    hVal = group[[1, 3]];
    label = "W=" <> ToString[wVal] <> ", H=" <> ToString[hVal];
    
    Tooltip[pts, label]
, {group, groupedData}];

plot1 = ListLogLinearPlot[plot1Data,
  PlotLabel -> "Rotational Stiffness of Clamp vs. Base Modulus",
  Frame -> True,
  FrameLabel -> {"Base Modulus (Eb) [Pa]", "Rotational Stiffness k_theta [N m/rad]"},
  GridLines -> Automatic,
  ImageSize -> Large
];
Print[plot1];


(* ========================================================================== *)
(* PLOT 2: Elastic Fixing Coefficient Analysis                                *)
(* ========================================================================== *)
(* Normalized Stiffness Ratio: R = kTheta / (Ec * I / L)                      *)

normalizedData = Map[Function[row,
    Block[{EbVal, W, H, kTh, cantInertia, normK},
        EbVal = row[[1]];
        W = row[[2]];
        H = row[[3]];
        kTh = Abs[row[[7]]];
        
        cantInertia = (W * H^3) / 12.0;
        normK = kTh / (Ec * cantInertia / Lc);
        
        {EbVal, normK}
    ]
], data];

plot2 = ListLogLinearPlot[normalizedData,
  PlotLabel -> "Normalized Rotational Stiffness vs Base Modulus",
  FrameLabel -> {"Base Modulus (Eb)", "k_theta / (Ec*I/L)"},
  GridLines -> Automatic,
  PlotStyle -> Red,
  ImageSize -> Large
];
Print[plot2];


(* ========================================================================== *)
(* PLOT 3: 3D Surface of Stiffness (for a fixed Eb)                           *)
(* ========================================================================== *)
(* Pick a specific Eb (e.g. the lowest one)                                   *)
uniqueEb = Union[data[[All, 1]]];
targetEb = uniqueEb[[1]]; (* Softest base *)

(* Select rows where Eb == targetEb *)
subset3D = Select[data, #[[1]] == targetEb &];

(* Extract {W, H, kTheta} -> {Col 2, Col 3, Col 7} *)
data3D = Map[{#[[2]], #[[3]], Abs[#[[7]]]} &, subset3D];

plot3 = ListPlot3D[data3D,
  PlotLabel -> "Rotational Stiffness vs Geometry (Eb = " <> ToString[NumberForm[targetEb, {3, 2}]] <> ")",
  AxesLabel -> {"Width", "Height", "kTheta"},
  Mesh -> All,
  ColorFunction -> "Rainbow",
  ImageSize -> Large
];
Print[plot3];

(* ========================================================================== *)
(* PLOT 4: Stress vs Geometry                                                 *)
(* ========================================================================== *)
(* Extract {W, H, Stress} -> {Col 2, Col 3, Col 8} *)
dataStress = Map[{#[[2]], #[[3]], #[[8]]} &, subset3D];

plot4 = ListPlot3D[dataStress,
  PlotLabel -> "Max Stress vs Geometry (Checking Validity)",
  AxesLabel -> {"Width", "Height", "SvmMax"},
  Mesh -> All,
  ColorFunction -> "TemperatureMap",
  ImageSize -> Large
];
Print[plot4];
