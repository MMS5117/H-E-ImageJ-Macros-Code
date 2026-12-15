// Batch ImageJ Macro for semi-automated SIOX workflow

inputDir = getDirectory("Choose input folder");
outputDir = getDirectory("Choose output folder");

fileList = getFileList(inputDir);

setBatchMode(false);

for (i = 0; i < fileList.length; i++) {
    name = fileList[i];
    fullPath = inputDir + name;

    // Skip directories
    if (File.isDirectory(fullPath))
        continue;

    // Process only likely image files
    lower = toLowerCase(name);
    if (!(endsWith(lower, ".vsi") || endsWith(lower, ".tif") || endsWith(lower, ".tiff") ||
          endsWith(lower, ".png") || endsWith(lower, ".jpg") || endsWith(lower, ".jpeg"))) {
        continue;
    }

    // Open image
    open(fullPath);

    // Store filename without extension
    file_name = File.getNameWithoutExtension(fullPath);

    // Convert to RGB
    run("RGB Color");

    // Launch SIOX
    run("SIOX: Simple Interactive Object Extraction");

    waitForUser(
        "Processing: " + file_name + "\n\n" +
        "In SIOX:\n" +
        "1. Draw BACKGROUND ROI on dermis\n" +
        "2. Draw FOREGROUND ROI on epidermis\n" +
        "3. Save segmenter\n" +
        "4. Click 'Create Mask'\n\n" +
        "When the mask is created and active, click OK."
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

    // Save CSV
    csvPath = outputDir + file_name + "_Outline.csv";
    saveAs("Results", csvPath);

    // Clean up
    run("Close All");
    if (isOpen("Results")) {
        selectWindow("Results");
        run("Close");
    }
}

print("Batch processing complete.");