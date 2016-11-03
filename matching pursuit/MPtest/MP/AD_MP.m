function [spectro]=AD_MP(data,params)%% choices for strongest channel
params.flags.plot_online=1  ;
params.flags.moving_window=1;
    
if params.flags.plot_online==1
   plotYN=1;
else
   plotYN=0;
end
%% chose modal most active channel
channel_index=1:64;

for sweep_id=data.sweep_sort.successful_sweeps
    amp_temp=min(data.filtered_lfp(params.search_win_samples(1):params.search_win_samples(2),:,sweep_id));
    spectro.StrongestChannel(sweep_id)  =   channel_index(amp_temp==min(amp_temp));
    spectro.EarliestChannel(sweep_id)   =   find(data.burst_timing.latency{sweep_id}==...
                                                 min(min(data.burst_timing.latency{sweep_id})),1,'first');
end; clear sweep_id channel_index amp_temp latency_temp
spectro.StrongestChannel(spectro.StrongestChannel==0)=NaN;
spectro.EarliestChannel(spectro.EarliestChannel==0)  =NaN;
% for biggest responder
spectro.channeltoanalyse=42;%spectro.StrongestChannel;
% spectro.channeltoanalyse=mode(spectro.StrongestChannel); % mode?

% for earliest responder
% spectro.channeltoanalyse=mode(spectro.EarliestChannel);

%% prepare data
spectro.MP.params.downres_factor=20;
for sweep_id=data.sweep_sort.successful_sweeps
    input(:,sweep_id)=downsample(squeeze(data.filtered_lfp(:,spectro.channeltoanalyse(sweep_id),sweep_id)),spectro.MP.params.downres_factor);
end
    spectro.MP.inputSignal=zeros(2^nextpow2(size(input,1)),size(input,2),1);
spectro.MP.inputSignal(1:size(input,1),:)=input;
spectro.MP.L  = size(spectro.MP.inputSignal,1); % signal length
spectro.MP.t  = (0:spectro.MP.L-1)/(params.Fs/spectro.MP.params.downres_factor);
clear input

% specify folderName and tag
% folderName = [pwd '/data/'];
folderName = ['/Users/aleksanderdomanski/Documents/MATLAB/MPtest' '/data/'];

tag = 'test/';

% Import the data
X = spectro.MP.inputSignal;
signalRange = [1 spectro.MP.L]; % full range
importData(X,folderName,tag,signalRange,params.Fs);

% perform Gabor decomposition
Numb_points = spectro.MP.L; % length of the signal
Max_iterations = 1000; % number of iterations
runGabor(folderName,tag,Numb_points, Max_iterations);
clear X signalRange Numb_points Max_iterations
%% Analyse
spectro.MP.params.gaborInfo{1} = getGaborData(folderName,tag,1);
spectro.MP.f = 0:(params.Fs/spectro.MP.params.downres_factor)/spectro.MP.L:(params.Fs/spectro.MP.params.downres_factor)/2;

for trial_id=1:size(spectro.MP.inputSignal,2)
    wrap=1;
    atomList=[]; % all atoms
    if isempty(atomList)
        disp(['Reconstructing trial ' num2str(trial_id) ', all atoms']);
    else
        disp(['Reconstructing trial ' num2str(trial_id) ', atoms ' num2str(atomList(1)) ':' nusm2str(atomList(end))]);
    end
    % reconstruct signal
    spectro.MP.rSignal{1}(:,trial_id)   = reconstructSignalFromAtomsMPP(spectro.MP.params.gaborInfo{1}{trial_id}.gaborData,spectro.MP.L,wrap,atomList);
    % reconstruct energy
    spectro.MP.rEnergy{1}(:,:,trial_id) = reconstructEnergyFromAtomsMPP(spectro.MP.params.gaborInfo{1}{trial_id}.gaborData,spectro.MP.L,wrap,atomList);
end
clear trial_id wrap tag folderName atomList
%% calculate means   
spectro.MP.rEnergy_baseline_mean{1}    =   zeros(numel(spectro.MP.f),size(spectro.MP.rEnergy{1},3));                    spectro.MP.rEnergy_baseline_mean{1}(spectro.MP.rEnergy_baseline_mean{1}==0)=NaN;
spectro.MP.rEnergy_window_mean{1}      =   zeros(numel(spectro.MP.f),size(spectro.MP.rEnergy{1},3));                    spectro.MP.rEnergy_window_mean{1}(spectro.MP.rEnergy_window_mean{1}==0)=NaN;
spectro.MP.rEnergy_Diff{1}             =   zeros(size(spectro.MP.rEnergy{1}));                                          spectro.MP.rEnergy_Diff{1}(spectro.MP.rEnergy_Diff{1}==0)=NaN;
spectro.MP.data_cutout{1}              =   zeros(400,size(spectro.MP.rEnergy{1},3));                                    spectro.MP.data_cutout{1}(spectro.MP.data_cutout{1}==0)=NaN;
spectro.MP.rEnergy_cutout{1}           =   zeros(size(spectro.MP.rEnergy{1},1),400,size(spectro.MP.rEnergy{1},3));      spectro.MP.rEnergy_cutout{1}(spectro.MP.rEnergy_cutout{1}==0)=NaN;

for trial_id=data.sweep_sort.successful_sweeps%1:size(spectro.MP.rEnergy{1},3)
    if params.flags.moving_window==1
        spectro.MP.burst_latency(trial_id)              =   round(data.burst_timing.latency{trial_id}(spectro.channeltoanalyse(trial_id)))+1;
        window_coordinates                              =   [spectro.MP.burst_latency(trial_id)-99, spectro.MP.burst_latency(trial_id)+300];       
    else
        window_coordinates                              = [200 600];
    end
    spectro.MP.rEnergy_baseline_mean{1}(:,trial_id)   = mean(squeeze((spectro.MP.rEnergy{1}(:,1:99,trial_id))),2);
    for tb_id=1:numel(spectro.MP.t)
        spectro.MP.rEnergy_Diff{1}(:,tb_id,trial_id)  = 10*(log10(spectro.MP.rEnergy{1}(:,tb_id,trial_id))-....
                                                        log10(spectro.MP.rEnergy_baseline_mean{1}(:,trial_id)));
    end
    spectro.MP.rEnergy_baseline_mean{1}(:,trial_id)   = mean(spectro.MP.rEnergy_Diff{1}(:,1:99,trial_id),2);
    spectro.MP.rEnergy_window_mean{1}(:,trial_id)     = mean(spectro.MP.rEnergy_Diff{1}(:,window_coordinates(1):window_coordinates(2),trial_id),2);
    spectro.MP.data_cutout{1}(:,trial_id)             = spectro.MP.inputSignal(window_coordinates(1):window_coordinates(2),trial_id);
    spectro.MP.rEnergy_cutout{1}(:,:,trial_id)        = spectro.MP.rEnergy_Diff{1}(:,window_coordinates(1):window_coordinates(2),trial_id);
end; clear trial_id tb_id
% plot(staggerplot(log10(spectro.MP.rEnergy_baseline_mean{1}),1,1e-7))
spectro.MP.rEnergy_Diff_mean_over_trials{1}  =    nanmean(spectro.MP.rEnergy_Diff{1},3); 
 
spectro.MP.rEnergy_baseline_mean_over_trials{1} =    nanmean(spectro.MP.rEnergy_baseline_mean{1},2); 
spectro.MP.rEnergy_baseline_SEM_over_trials{1}  =    nansem (spectro.MP.rEnergy_baseline_mean{1},2); 
spectro.MP.rEnergy_window_mean_over_trials{1}   =    nanmean(spectro.MP.rEnergy_window_mean{1},2); 
spectro.MP.rEnergy_window_SEM_over_trials{1}    =    nansem (spectro.MP.rEnergy_window_mean{1},2); 
spectro.MP.data_cutout_mean_over_trials{1}      =    nanmean(spectro.MP.data_cutout{1},2);  
spectro.MP.data_cutout_SEM_over_trials{1}       =    nansem (spectro.MP.data_cutout{1},2);
spectro.MP.rEnergy_cutout_mean_over_trials{1}   =    nanmean(spectro.MP.rEnergy_cutout{1},3);  
spectro.MP.rEnergy_cutout_SEM_over_trials{1}    =    nansem (spectro.MP.rEnergy_cutout{1},3);
%% plot 
if plotYN==1
figure;
% plot mean

subplot(321); hold on
plot(spectro.MP.t,spectro.MP.inputSignal(:,data.sweep_sort.successful_sweeps)); 
plot(spectro.MP.t,spectro.MP.rSignal{1}(:,data.sweep_sort.successful_sweeps),'k');
axis([0 1 -Inf Inf])

subplot(323);
imagesc(spectro.MP.t,spectro.MP.f,spectro.MP.rEnergy_Diff_mean_over_trials{1}); shading interp;
axis([0 1 0 100]); caxis([ 0 30])
xlabel('Time (s)'); ylabel('Frequency (Hz)');
axis xy

subplot(325); hold on
plot(spectro.MP.f,spectro.MP.rEnergy_baseline_mean_over_trials{1},'k')
ciplot(spectro.MP.rEnergy_baseline_mean_over_trials{1} - spectro.MP.rEnergy_baseline_SEM_over_trials{1},...
       spectro.MP.rEnergy_baseline_mean_over_trials{1} + spectro.MP.rEnergy_baseline_SEM_over_trials{1},...
       spectro.MP.f,'k');
plot(spectro.MP.f,spectro.MP.rEnergy_window_mean_over_trials{1},'b')
ciplot(spectro.MP.rEnergy_window_mean_over_trials{1} - spectro.MP.rEnergy_window_SEM_over_trials{1},...
       spectro.MP.rEnergy_window_mean_over_trials{1} + spectro.MP.rEnergy_window_SEM_over_trials{1},...
       spectro.MP.f,'b');
axis([0 100 -10 50])
% set(gca,'XScale','log')

% Plot aligned
subplot(322); hold on
plot(1:400,spectro.MP.data_cutout{1}(:,data.sweep_sort.successful_sweeps)); 

subplot(324);
imagesc(1:400,spectro.MP.f,spectro.MP.rEnergy_cutout_mean_over_trials{1}); shading interp;
axis([0 400 0 100]); caxis([ 0 30])
xlabel('Time (s)'); ylabel('Frequency (Hz)');
axis xy

subplot(313); hold on
plot(spectro.MP.f,spectro.MP.rEnergy_baseline_mean_over_trials{1},'k')
ciplot(spectro.MP.rEnergy_baseline_mean_over_trials{1} - spectro.MP.rEnergy_baseline_SEM_over_trials{1},...
       spectro.MP.rEnergy_baseline_mean_over_trials{1} + spectro.MP.rEnergy_baseline_SEM_over_trials{1},...
       spectro.MP.f,'k');
plot(spectro.MP.f,spectro.MP.rEnergy_window_mean_over_trials{1},'b')
ciplot(spectro.MP.rEnergy_window_mean_over_trials{1} - spectro.MP.rEnergy_window_SEM_over_trials{1},...
       spectro.MP.rEnergy_window_mean_over_trials{1} + spectro.MP.rEnergy_window_SEM_over_trials{1},...
       spectro.MP.f,'b');
axis([0 100 -10 50])
% set(gca,'XScale','log')
%% plot individual trial
for trial_id=data.sweep_sort.successful_sweeps %1:size(spectro.MP.rEnergy{1},3)
figure
subplot(311); hold on
plot(spectro.MP.t,spectro.MP.inputSignal(:,trial_id)); 
plot(spectro.MP.t,spectro.MP.rSignal{1}(:,trial_id),'k');
axis([0 1 -Inf Inf])
title(['Condition 1, trial: ' num2str(trial_id)]); xlabel('Time (s)');

subplot(312);
imagesc(spectro.MP.t,spectro.MP.f,spectro.MP.rEnergy_Diff{1}(:,:,trial_id)); shading interp;
        axis([0 1 0 100]); caxis([ -10 50])
xlabel('Time (s)'); ylabel('Frequency (Hz)');
axis xy

subplot(313); hold on
plot(spectro.MP.f,spectro.MP.rEnergy_baseline_mean{1}(:,trial_id),'k')
plot(spectro.MP.f,spectro.MP.rEnergy_window_mean{1}(:,trial_id),'b')
axis([0 100 -10 50])
% set(gca,'XScale','log')
end; clear trial_id
end
assignin('base', 'spectro', spectro);

