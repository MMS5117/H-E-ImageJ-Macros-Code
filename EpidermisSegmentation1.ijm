// ImageJ Macro: SIOX segmentation workflow
// This version allows you to segment your images with SIOX interactively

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
run("SIOX: Simple Interactive Object Extraction");

// Manual segmentation step
waitForUser(
    "Manual SIOX step required:\n\n" +
    "- Draw BACKGROUND ROI on dermis\n" +
    "- Draw FOREGROUND ROI on epidermis\n" +
    "- Save segmenter\n" +
    "- Click 'Create Mask'\n\n" +
    "Press OK only after the mask image is visible and active."
);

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
