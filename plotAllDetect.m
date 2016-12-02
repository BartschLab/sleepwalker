%%Script to plot spindle/seizure detection results from .mat file
clear;
close all;
%% read .mat file
% instructions = ['    > Please select file to be plotted...'];
% str = input(instructions,'s');
%Prompt for the .mat files to be loaded
[filename,pathname]=uigetfile('*.mat');
%Load the .mat file selected above
load([pathname,filename]);

%% select what type of event you want to plot
str='0';
while(str ~= 'z' && str ~= 's' && str ~= 'n' && str ~= 'm' && str ~= 'a')
    prompt = '   > What type of event would you like to plot? Seizure = z. Spindle = s. Neither = n. Unsure = m. All = a. ';
    str = input(prompt,'s');
    %If user presses enter without entering a character,
    %str will be empty, causing the while loop to fail. So if
    %str is empty, put a dummy character to make the code
    %throgh the loop again
    if(isempty(str) ||length(str)>=2)
        str='0';
    end

    if  str == 'z';
        spindleIdx=find(all_detect.sz_events~=0);
%         all_detect.opt.detect='seizure';
    elseif str == 's'
        spindleIdx=find(all_detect.sp_events~=0);
%         all_detect.opt.detect='spindle';
    elseif str == 'n'
        spindleIdx=find(all_detect.non_events~=0);
%         all_detect.opt.detect='non';
    elseif str == 'm'
        spindleIdx=find(all_detect.unsure_events~=0);
%         all_detect.opt.detect='unsure';
    elseif str == 'a'
        spindleIdx=1:all_detect.manualDetectNum;
%         all_detect.opt.detect='all (seizure/spindle/non/unsure) ';
    else
        fprintf('   > Invalid answer! Try again...\n');
    end
end
%Extract wanted detections
for(k=1:length(spindleIdx))
    spindle(k)=all_detect.spindle(spindleIdx(k));
end

%% basic analysis 
[stats]=sw_get_stats(all_detect.dat,spindle,all_detect.opt);

%% mk summary figure
if all_detect.opt.plt
    [fh]= sw_plot_detection(all_detect.dat,spindle, stats,all_detect.opt);
else
    fh=[];
end