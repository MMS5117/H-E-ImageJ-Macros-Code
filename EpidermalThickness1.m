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
varOfInterest = {'Name','Mean distance (mm)'};
varOfInterest2 = {'Participant','Take','Mean distance (mm)'};

TableY = table;
TablePre = table;
TablePost = table;

%%
% basefolderPath = 'C:\Users\mms5117\OneDrive - Imperial College London\PhD\Manchester\UoM Study\Histology\H&E\Batch1\';
basefolderPath = 'C:\Users\mms5117\OneDrive - Imperial College London\PhD\Manchester\UoM Study\Histology\H&E\Batch1\OutlineNoHF\';

% Create Folder
CreateFolderName = {'Epidermal Thickness'};

% Check if the folder exists
for crn = 1:length(CreateFolderName)
    folderPathH = fullfile(basefolderPath, CreateFolderName{crn});
    if ~isfolder(folderPathH)
        % Create the folder if it doesn't exist
        mkdir(folderPathH);
    end
end

basefolderPathP = strcat(basefolderPath, 'Epidermal Thickness\');
% basefolderPathEAges = strcat(basefolderPath, 'Epidermal Thickness\Ages\');

%%
% Get a list of all CSV files in the folder
fileList = dir(fullfile(basefolderPath, '*.csv'));
fileNames = {fileList.name};

% Initialize arrays to store calculated values
numFiles = length(fileNames);
T = cell(numFiles,length(varOfInterest));
T_subdiv = cell(numFiles,length(varOfInterest2));

for i = 1:numFiles
    % Read the file
    filePath = fullfile(basefolderPath, fileNames{i});
    [~, file_name, ~] = fileparts(fileNames{i}); % Extract the file name without xlsx
    Name = strcat(file_name(1:5), file_name(12:14));
    T{i,1} = Name;
    T_subdiv{i,1} = file_name(1:5);
    T_subdiv{i,2} = file_name(13:14);
    A = readtable(filePath); %,'VariableNamingRule','preserve');
    % remove useless first 2 columns
    % also 3rd and final columns because they have the lines that join the
    % two outlines and so aren't helpful
    A2 = A(:,[4:end-1]);
    nCols = size(A2, 2);
    pixelsBetween = zeros(1, nCols);

    for col = 1:nCols
        c = table2array(A2(:, col));
        rows225 = find(c,255); % outputs 2 values [first 225, last 255]

        if numel(rows225) >= 2
            topLine = rows225(1);
            bottomLine = rows225(end);
            middleRegion = bottomLine - topLine;
            pixelsBetween(col) = middleRegion;
        else
            pixelsBetween(col) = NaN;
        end
    end
    % calculate mean
    meanPixels = mean(pixelsBetween);
    % convert from pixels to distance
    meanDistance = meanPixels * d;
    T{i,2} = meanDistance;
    T_subdiv{i,3} = meanDistance;

    Tab = array2table(T_subdiv(i,:));
    % Now split in terms of age 
    if contains(Name, Young)
        TableY = [TableY; Tab];
    elseif contains (Name, Pre)
        TablePre = [TablePre; Tab];
    elseif contains (Name, Post)
        TablePost = [TablePost; Tab];
    end

end

%% Variable Names
Total = array2table(T);
Total_subdiv = array2table(T_subdiv);

% Total.Properties.VariableNames = varOfInterest;
% Total_subdiv.Properties.VariableNames = varOfInterest2;
TableY.Properties.VariableNames = varOfInterest2;
% TablePre.Properties.VariableNames = varOfInterest2;
% TablePost.Properties.VariableNames = varOfInterest2;

%% Export Total Table
outputFileNameT = strcat(basefolderPathP,'EpdThick_Total.csv');
writetable(Total, outputFileNameT,'WriteVariableNames',true)
outputFileNameT_subdiv = strcat(basefolderPathP,'EpdThick_Total_subdiv.csv');
writetable(Total_subdiv, outputFileNameT_subdiv,'WriteVariableNames',true)

%% Export Tables for Young Pre and Post
% Output YOUNG V&D Files
outputFileNameY = strcat(basefolderPathP,'EpdThick_Y.csv');
writetable(TableY, outputFileNameY,'WriteVariableNames',true)

% Output PRE V&D Files
outputFileNamePre = strcat(basefolderPathP,'EpdThick_Pre.csv');
writetable(TablePre, outputFileNamePre,'WriteVariableNames',true)

% Output POST V&D Files
outputFileNamePost = strcat(basefolderPathP,'EpdThick_Post.csv');
writetable(TablePost, outputFileNamePost,'WriteVariableNames',true)