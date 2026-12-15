# H&E ImageJ Macros and Code
ImageJ macros and MATLAB code to process H&amp;E histology images.
NOTE, the segmentation code using SIOX plugin can be used to segment other types of images as long as there is enough contrast between two regions.

## H&E ImageJ Macros
SIOX is an interactive plugin that can be used to separate Epidermis from Dermis or any other two features as long as they are distinct in shade/colour. When you interactively segment using the plugin, you can save a `.siox` file which you can call in the macro to apply the same segmentation to another image.

| No. | File Name | Notes |
|---:|---|---|
| 1 | `EpidermisSegmentation1` | Segment your images with SIOX interactively. |
| 2 | `EpidermisSegmentation1Batch` | Same as EpidermisSegmentation1 but applies to a folder (e.g. have to use SIOX interactively for every image). |
| 3 | `EpidermisSegmentation2` | Segment your images using a pre-defined segmentation file. This requires having used EpidermisSegmentation1 on a representative image and saving the `.siox` file to then be called in this macro. Note, this macro currently calls two different `.siox` files to segment the images with. The basic H&E images use MSA01_03; the overstained images use MSA09_03. Comment out the line you do not want to use.|
| 4 | `EpidermisSegmentation2Batch` | Same as EpidermisSegmentation2 but applies to a folder (e.g. will automatically apply SIOX to every image using the defined `.siox` file called in this macro. |

## H&E MATLAB Code

| No. | File Name | Notes |
|---:|---|---|
| 1 | `EpidermalThickness1` | Calculates the mean thickness of epidermis using the array of 0s and 255s outputted from ImageJ macros above. NOTE, you must input the correct pixel-to-distance conversion to get values in the correct scale. |
| 2 | `DEJmeasurements3_notoolbox` | Extracts the DEJ by taking the bottom outline from the extracted epidermis. |
