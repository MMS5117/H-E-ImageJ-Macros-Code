clc
clear variables
close all

%% Age Category Folders
Post = {'MSA02','MSA06','MSA08','MSA10','MSA11','MSA15','MSA16'};
Pre = {'MSA01','MSA03','MSA04','MSA07'};
Young = {'MSA05','MSA09','MSA13','MSA14','MSA17','MSA18'};

%% Variables
%%%%%%%%%%%%%
% FILL THIS In
% Pixel to distance ratio
d = 1.375017803;
%%%%%%%%%%%%%
varOfInterest = {'Name','DPm (um2)','RRm (um2)','Total Area (um2)'};
varOfInterest2 = {'Participant','Take','DPm (um2)','RRm (um2)','Total Area (um2)'};
% varOfInterest = {'Name','DPm (um2)','RRm (um2)','Total Area (um2)','DPm height (um)','RRm height (um)'};
% varOfInterest2 = {'Participant','Take','DPm (um2)','RRm (um2)','Total Area (um2)','DPm height (um)','RRm height (um)'};
sumvars = {'Name','Max Height Above', 'Max Height Below', 'Mean Height Above', 'SD Above', 'Mean Height Below', 'SD Below', 'Median Height Above', 'Median Height Below','No. Points Above','No. Points Below','Peak-to-Valley'};
varOfInterest3 = {'Name', 'Heights Above','Heights Below'};

TableY = table;
TablePre = table;
TablePost = table;
TableYsum = table;
TablePresum = table;
TablePostsum = table;
allHeightsTable = table;
HeightsY = table;
HeightsPre = table;
HeightsPost = table;

%%
basefolderPathOG = 'C:\Users\mms5117\OneDrive - Imperial College London\PhD\Manchester\UoM Study\Histology\H&E\Batch1\';
basefolderPath = strcat(basefolderPathOG, 'DEJ Undulation2\');

% Create Folder
CreateFolderName = {'Summary','Heights'};

% Check if the folder exists
for crn = 1:length(CreateFolderName)
    folderPathH = fullfile(basefolderPath, CreateFolderName{crn});
    if ~isfolder(folderPathH)
        % Create the folder if it doesn't exist
        mkdir(folderPathH);
    end
end

basefolderPathS = strcat(basefolderPath, 'Summary\');
basefolderPathH = strcat(basefolderPath, 'Heights\');
% basefolderPathEAges = strcat(basefolderPath, 'Epidermal Thickness\Ages\');

%%
% Get a list of all CSV files in the folder
fileList = dir(fullfile(basefolderPathOG, '*.csv'));
fileNames = {fileList.name};

% Initialize arrays to store calculated values
numFiles = length(fileNames);
T = cell(numFiles,length(varOfInterest));
T_subdiv = cell(numFiles,length(varOfInterest2));
TableSummary = cell(numFiles,length(sumvars));
T_heights = cell(numFiles,length(varOfInterest3));

for i = 1:numFiles
    % Read the file
    filePath = fullfile(basefolderPathOG, fileNames{i});
    [~, file_name, ~] = fileparts(fileNames{i}); % Extract the file name without xlsx
    Name = strcat(file_name(1:5), file_name(12:14));
    [T{i,1},TableSummary{i,1},T_heights{i,1}] = deal(Name);
    T_subdiv{i,1} = file_name(1:5);
    T_subdiv{i,2} = file_name(13:14);
    A = readtable(filePath); %,'VariableNamingRule','preserve');
    % remove useless first 2 columns
    % also 3rd and final columns because they have the lines that join the
    % two outlines and so aren't helpful
    A2 = A(:,[4:end-1]);
    A3 = A2;

    if istable(A3)
        M = table2array(A3);
    else
        M = A3;
    end

    BW = (M == 255);
    CC = bwconncomp(BW);

    [r,c] = find(M == 255);
    
    % figure
    % subplot(1,3,1)
    % plot(c, r, 'b-', 'MarkerSize', 8)
    % set(gca, 'YDir', 'reverse')
    % axis equal
    % grid on
    % title('Epidermis & DEJ')

    stats = regionprops(CC, 'Centroid', 'PixelIdxList');

    centroidY = zeros(numel(stats), 1);
    for k = 1:numel(stats)
        centroidY(k) = stats(k).Centroid(2);
    end

    [~, upperIdx] = min(centroidY);
    BW(stats(upperIdx).PixelIdxList) = 0;

    M_removed = uint8(BW) * 255;

    [row, col] = find(M_removed == 255);

    % subplot(1,3,2)
    % plot(col, row, 'b-', 'MarkerSize', 8)
    % set(gca, 'YDir', 'reverse')
    % axis equal
    % grid on
    % title('DEJ only')

    %% Median Plane
    % Want to fit a second order polynomial to the DEJ (y=ax^2+bx+c)
    % Apply a moving average filter (window size X) to the column
    row_s = smoothdata(row, 'movmean', 5);
    % Convert from pixels to um
    col = col*d;
    row_s = row_s*d;
    % Remove NaNs before fitting
    valid = ~isnan(row_s) & ~isnan(col);
    col_v = col(valid);
    row_v = row_s(valid);

    %% L1 Regression via IRLS (No Toolbox Required)
    % =========================================================
    % Build the Vandermonde matrix for a 2nd-order polynomial
    A = [col_v.^2, col_v, ones(size(col_v))];

    % --- IRLS Parameters ---
    maxIter = 100;
    tol     = 1e-6;
    epsilon = 1e-6;   % small value to avoid division by zero

    % --- Initial guess using standard least squares (polyfit) ---
    p_L1 = A \ row_v;

    for iter = 1:maxIter
        p_old    = p_L1;

        % Compute residuals
        residuals = row_v - A * p_L1;

        % Compute weights: w = 1 / |residual| (with epsilon for stability)
        weights   = 1 ./ max(abs(residuals), epsilon);

        % Weighted least squares solve
        W    = diag(weights);
        p_L1 = (A' * W * A) \ (A' * W * row_v);

        % Check convergence
        if norm(p_L1 - p_old) < tol
            fprintf('IRLS converged in %d iterations\n', iter);
            break;
        end
    end

    medianPlane = A * p_L1;   % evaluated at col_v

    % --- Residuals ---
    % Positive residual = data point is ABOVE the plane
    % Negative residual = data point is BELOW the plane
    dis = row_v - medianPlane;

    % --- Trapezoidal integration for accurate area (accounts for spacing) ---
    % Area Above: where data is above the median plane (dis > 0)
    maskAbove        = dis > 0;
    disAbove         = dis;
    disAbove(~maskAbove) = 0;
    areaAbove        = trapz(col_v, disAbove);   % units: um^2

    % Area Below: where data is below the median plane (dis < 0)
    maskBelow        = dis < 0;
    disBelow         = -dis;                     % make positive
    disBelow(~maskAbove) = disBelow(~maskAbove); % already positive
    disBelow(maskAbove)  = 0;
    areaBelow        = trapz(col_v, disBelow);   % units: um^2

    totalArea = areaAbove + areaBelow;

    % Add Areas to tables
    [T{i,2},T_subdiv{i,3}] = deal(areaAbove);
    [T{i,3},T_subdiv{i,4}] = deal(areaBelow);
    [T{i,4},T_subdiv{i,5}] = deal(totalArea);

    % % --- Display Results ---
    % fprintf('Area Above Median Plane : %.4f um^2\n', areaAbove);
    % fprintf('Area Below Median Plane : %.4f um^2\n', areaBelow);
    % fprintf('Total Area              : %.4f um^2\n', totalArea);

    %% Height Measurements Above and Below Median Plane

    % --- Raw vertical distances from median plane ---
    heights = row_v - medianPlane;   % positive = above, negative = below

    % --- Points ABOVE the median plane ---
    aboveIdx      = heights > 0;
    heightsAbove  = heights(aboveIdx);
    colAbove      = col_v(aboveIdx);

    maxHeightAbove  = max(heightsAbove);
    meanHeightAbove = mean(heightsAbove);
    medHeightAbove  = median(heightsAbove);
    stdHeightAbove  = std(heightsAbove);
    numAbove        = sum(aboveIdx);

    % --- Points BELOW the median plane ---
    belowIdx      = heights < 0;
    heightsBelow  = abs(heights(belowIdx));   % convert to positive depths
    colBelow      = col_v(belowIdx);

    maxHeightBelow  = max(heightsBelow);
    meanHeightBelow = mean(heightsBelow);
    medHeightBelow  = median(heightsBelow);
    stdHeightBelow  = std(heightsBelow);
    numBelow        = sum(belowIdx);
    peakToValley = maxHeightAbove + maxHeightBelow;

    % [T{i,5},T_subdiv{i,6}] = deal(meanheightAbove);
    % [T{i,6},T_subdiv{i,7}] = deal(meanheightBelow);

    % Summary Table
    TableSummary{i,2} = maxHeightAbove;
    TableSummary{i,3} = maxHeightBelow;    
    TableSummary{i,4} = meanHeightAbove;
    TableSummary{i,5} = stdHeightAbove;
    TableSummary{i,6} = meanHeightBelow;
    TableSummary{i,7} = stdHeightBelow;
    TableSummary{i,8} = medHeightAbove;
    TableSummary{i,9} = medHeightBelow;
    TableSummary{i,10} = numAbove;
    TableSummary{i,11} = numBelow;
    TableSummary{i,12} = peakToValley;

    %% Save heights
    % T_heights{i,2} = heightsAbove;
    % T_heights{i,3} = heightsBelow;

    % Pad the shorter array with NaNs so both columns are the same length
    maxLen = max(length(heightsAbove), length(heightsBelow));

    paddedAbove = nan(maxLen, 1);
    paddedBelow = nan(maxLen, 1);

    paddedAbove(1:length(heightsAbove)) = heightsAbove;
    paddedBelow(1:length(heightsBelow)) = heightsBelow;

    % Build a small table for this file
    fileTable = table(paddedAbove, paddedBelow, ...
        repmat({Name}, maxLen, 1), ...
        'VariableNames', {'HeightAbove_um', 'HeightBelow_um', 'FileName'});

    % Append to the master table
    allHeightsTable = [allHeightsTable; fileTable];

    % % --- Print Summary Table ---
    % fprintf('\n========================================\n');
    % fprintf('       Height Measurement Summary       \n');
    % fprintf('========================================\n');
    % fprintf('%-25s %10s %10s\n',    'Metric',        'Above (um)', 'Below (um)');
    % fprintf('----------------------------------------\n');
    % fprintf('%-25s %10.4f %10.4f\n', 'Max Height',    maxHeightAbove,  maxHeightBelow);
    % fprintf('%-25s %10.4f %10.4f\n', 'Mean Height',   meanHeightAbove, meanHeightBelow);
    % fprintf('%-25s %10.4f %10.4f\n', 'Median Height', medHeightAbove,  medHeightBelow);
    % fprintf('%-25s %10.4f %10.4f\n', 'Std Dev',       stdHeightAbove,  stdHeightBelow);
    % fprintf('%-25s %10d %10d\n',     'Num Points',    numAbove,        numBelow);
    % fprintf('----------------------------------------\n');
    % fprintf('%-25s %10.4f um\n',     'Peak-to-Valley', peakToValley);
    % fprintf('========================================\n\n');

    %% --- Plot ---
    figure;
    plot(col_v, row_v,      'b-',  'LineWidth', 1.5, 'DisplayName', 'Smoothed Line'); hold on;
    plot(col_v, medianPlane,'r--', 'LineWidth', 2,   'DisplayName', 'Median Plane (L1)');

    % Shade area above
    fill([col_v; flipud(col_v)], ...
        [max(row_v, medianPlane); flipud(medianPlane)], ...
        'g', 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Area Above');

    % Shade area below
    fill([col_v; flipud(col_v)], ...
        [min(row_v, medianPlane); flipud(medianPlane)], ...
        'r', 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', 'Area Below');

    % --- Mark Maximum Height Above --- 
    [~, idxMaxAbove] = max(heights .* maskAbove);   % max above point
    plot(col_v(idxMaxAbove), row_v(idxMaxAbove), ...
        'g^', 'MarkerSize', 10, 'MarkerFaceColor', 'g', ...
        'DisplayName', sprintf('Max Above: %.4f um', maxHeightAbove));

    % Vertical line showing max height above
    plot([col_v(idxMaxAbove), col_v(idxMaxAbove)], ...
        [medianPlane(idxMaxAbove), row_v(idxMaxAbove)], ...
        'g-', 'LineWidth', 1.5, 'HandleVisibility', 'off');

    % --- Mark Maximum Depth Below ---
    [~, idxMaxBelow] = max(-heights .* belowIdx);   % max below point
    plot(col_v(idxMaxBelow), row_v(idxMaxBelow), ...
        'rv', 'MarkerSize', 10, 'MarkerFaceColor', 'r', ...
        'DisplayName', sprintf('Max Below: %.4f um', maxHeightBelow));

    % Vertical line showing max depth below
    plot([col_v(idxMaxBelow), col_v(idxMaxBelow)], ...
        [row_v(idxMaxBelow), medianPlane(idxMaxBelow)], ...
        'r-', 'LineWidth', 1.5, 'HandleVisibility', 'off');

    % --- Annotate Peak-to-Valley ---
    text(col_v(idxMaxAbove), row_v(idxMaxAbove), ...
        sprintf('  Pk-Vly: %.4f um', peakToValley), ...
        'FontSize', 9, 'Color', 'k');

    legend; grid on;
    xlabel('Position (um)'); ylabel('Height (um)');
    title('Line Profile vs Median Plane');

    %% Split tables
    Tab = array2table(T_subdiv(i,:));
    Tabsum = array2table(TableSummary(i,:));
    % Now split in terms of age 
    if contains(Name, Young)
        TableY = [TableY; Tab];
        TableYsum = [TableYsum; Tabsum];
        HeightsY = [HeightsY; fileTable];
    elseif contains (Name, Pre)
        TablePre = [TablePre; Tab];
        TablePresum = [TablePresum; Tabsum];
        HeightsPre = [HeightsPre; fileTable];
    elseif contains (Name, Post)
        TablePost = [TablePost; Tab];
        TablePostsum = [TablePostsum; Tabsum];
        HeightsPost = [HeightsPost; fileTable];
    end

    close all

end

%% Variable Names
Total = array2table(T);
Total_subdiv = array2table(T_subdiv);
Total_sum = array2table(TableSummary);

Total.Properties.VariableNames = varOfInterest;
Total_subdiv.Properties.VariableNames = varOfInterest2;
TableY.Properties.VariableNames = varOfInterest2;
TablePre.Properties.VariableNames = varOfInterest2;
TablePost.Properties.VariableNames = varOfInterest2;

Total_sum.Properties.VariableNames = sumvars;
TableYsum.Properties.VariableNames = sumvars;
TablePresum.Properties.VariableNames = sumvars;
TablePostsum.Properties.VariableNames = sumvars;

%% Export Total Table
outputFileNameT = strcat(basefolderPath,'DEJ_Total.csv');
writetable(Total, outputFileNameT,'WriteVariableNames',true)

outputFileNameT_subdiv = strcat(basefolderPathS,'DEJ_Total_subdiv.csv');
writetable(Total_subdiv, outputFileNameT_subdiv,'WriteVariableNames',true)

outputFileNameT_sum = strcat(basefolderPathS,'DEJ_Total_sum.csv');
writetable(Total_sum, outputFileNameT_sum,'WriteVariableNames',true)

outputFileNameTH = strcat(basefolderPathH,'DEJheights_Total.csv');
writetable(allHeightsTable, outputFileNameTH,'WriteVariableNames',true)

%% Export Tables for Young Pre and Post
% Output YOUNG V&D Files
outputFileNameY = strcat(basefolderPath,'DEJ_Y.csv');
writetable(TableY, outputFileNameY,'WriteVariableNames',true)

% Output PRE V&D Files
outputFileNamePre = strcat(basefolderPath,'DEJ_Pre.csv');
writetable(TablePre, outputFileNamePre,'WriteVariableNames',true)

% Output POST V&D Files
outputFileNamePost = strcat(basefolderPath,'DEJ_Post.csv');
writetable(TablePost, outputFileNamePost,'WriteVariableNames',true)

%% Summary
% Output YOUNG V&D Files
outputFileNameYsum = strcat(basefolderPathS,'DEJ_Ysum.csv');
writetable(TableYsum, outputFileNameYsum,'WriteVariableNames',true)

% Output PRE V&D Files
outputFileNamePresum = strcat(basefolderPathS,'DEJ_Presum.csv');
writetable(TablePresum, outputFileNamePresum,'WriteVariableNames',true)

% Output POST V&D Files
outputFileNamePostsum = strcat(basefolderPathS,'DEJ_Postsum.csv');
writetable(TablePostsum, outputFileNamePostsum,'WriteVariableNames',true)

%% 
%HeightsPost
% Output YOUNG V&D Files
outputFileNameYH = strcat(basefolderPathH,'DEJheights_Y.csv');
writetable(HeightsY, outputFileNameYH,'WriteVariableNames',true)

% Output PRE V&D Files
outputFileNamePreH = strcat(basefolderPathH,'DEJheights_Pres.csv');
writetable(HeightsPre, outputFileNamePreH,'WriteVariableNames',true)

% Output POST V&D Files
outputFileNamePostH = strcat(basefolderPathH,'DEJheights_Post.csv');
writetable(HeightsPost, outputFileNamePostH,'WriteVariableNames',true)
