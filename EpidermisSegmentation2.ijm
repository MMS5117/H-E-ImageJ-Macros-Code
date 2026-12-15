// ImageJ Macro: SIOX segmentation workflow
// This version uses a PRE-DEFINED SEGMENTATION FILE
// Line 21 = basic file (based on MSA01_03)
// Line 22 = overstained file (based on MSA09_03)

// Select folders
inputDir = getDirectory("Choose input folder");
outputDir = getDirectory("Choose output folder");

// Select image
inputPath = File.openDialog("Select a .vsi image");
open(inputPath);

// Store filename without extension
file_name = File.getNameWithoutExtension(inputPath);

// Convert image to RGB
run("RGB Color");

// Launch SIOX
run("Apply saved SIOX segmentator", "browse=[C:/Users/MMS5117/OneDrive - Imperial College London/PhD/Manchester/UoM Study/Histology/H&E/H&E/segmentator-MSA01-1 H&E_03 (RGB).siox] siox=[C:/Users/MMS5117/OneDrive - Imperial College London/PhD/Manchester/UoM Study/Histology/H&E/H&E//segmentator-MSA01-1 H&E_03 (RGB).siox]");
//run("Apply saved SIOX segmentator", "browse=[C:/Users/MMS5117/OneDrive - Imperial College London/PhD/Manchester/UoM Study/Histology/H&E/H&E/segmentator-MSA09-1 H&E_03 (RGB).siox] siox=[C:/Users/MMS5117/OneDrive - Imperial College London/PhD/Manchester/UoM Study/Histology/H&E/H&E//segmentator-MSA09-1 H&E_03 (RGB).siox]");
waitForUser;

// Fill holes
// Replace with exact MorphoLibJ recorded command if needed
run("Fill Holes");

// Save filled mask
maskPath = outputDir + file_name + "_Mask-fillHoles.tif";
saveAs("Tiff", maskPath);

// Outline
run("Outline");

// Save outline image
outlinePath = outputDir + file_name + "_Outline.tif";
saveAs("Tiff", outlinePath);

// Convert outline image to results
run("Image to Results");
waitForUser;

// Save CSV
csvPath = outputDir + file_name + "_Outline.csv";
saveAs("Results", csvPath);

// Clean up
run("Close All");
if (isOpen("Results")) {
    selectWindow("Results");
    run("Close");
}
