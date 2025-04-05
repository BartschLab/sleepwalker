function [dat]=sw_noise_rejection(dat,opt)
% %sleepwalker help---------------------------------------------------------
% sw_simple_noise rejection 

%  sleepwalker simple noise rejection
%  detect extreme values  in signal based on squared - zscored signal
% case 1  switch off

%  inputs: dat = sw data structure
% 
%  options are now in opt: 
%           opt.noiselime = noise threshold in SD 
%           opt.manualnoiserejection  = flag for reviewing detected noise manually [0/1]
%
%  example: [dat]=sw_simple_noise_rejection(dat, opt)  
%
%  outputs:
%          updated dat with noise structure that contains indices, start, end times for noise
%                   epochs
%
% Ullrich Bartsch
% ubartsch(at)gmail.com
% %------------------------------------------------------------------------

%get noise threshold
nthreshold = opt.noiselim; % in SD of the input signal

%default time window to exclude around each noise detection 
nswin= opt.noisewin*dat.fs; % in samples


fprintf('\n   sw > sleepwalker noise rejection \n')
if ~opt.noisedetect
         fprintf('%s \n', '   sw > noise rejection turned off! ' )
         noise.ind=[];
         return
end

if isfield (opt,'resultsdn')
     dnsv=opt.resultsdn;
 else
     dnsv=opt.pat;
end
 
if  isfield(opt, 'id')      
    fnsv=[dnsv opt.id '_'  dat.ch_list{1} '_noise.mat'];
else
    fnsv=[dnsv opt.fn '_'  dat.ch_list{1} '_noise.mat'];
end

if exist(fnsv, 'file') && ~opt.again
    % load previously computed noise detection for channel
    disp (['   sw > loading previously computed noise rejection for channel ' dat.ch_list{1} ] )
    load(fnsv,'noise')
else


    %% start with previous rejections eg Hjorth based
    % noise0=zeros(size(dat.csc));
    if isfield (dat, 'noise') && isfield(dat.noise, 'noisex0')
        noisex0 = dat.noise.noisex0';
    else
        noisex0=logical(zeros(size(dat.csc)));
    end
    
    
    
    %% add saturated signal as noise if option if selected
    %satval=499; testing
    if isfield(opt,'satval') && ~isempty(opt.satval)
        noisex1 = (dat.csc>=opt.satval) | (dat.csc<=-opt.satval);
    else
        noisex1 =logical(zeros(size(dat.csc)));
    end 
    
    %% add noise based on time points 
    % noise based on preselected time ranges
    noisex2=logical(zeros(size(dat.csc)));
    if isfield(opt, 'exclude') && ~isempty(opt.exclude)
       
       for i=1:size(opt.exclude,1) 
           if ~isnan(opt.exclude(i,1))
             kx = dat.ts>=opt.exclude(i,1) & dat.ts<=opt.exclude(i,2);
             noisex2(kx) = true; 
           end
       end
        
    end
    
    %% add noise mask based on scoring exlcude W
    %noisex3=zeros(size(dat.csc));
    noisex3 = [dat.scoring.cont ==  'W']';
      
    
    %% zscore the broadband signal and create logical mask to exclude very high voltage data points
    % prescan for very high noise in raw sqaured data
    [pks0,locs0,w0,p0] = findpeaks((dat.csc).^2,'MinPeakProminence', 1e5);
    noisex4 = zeros(size(dat.csc));
    for i=1:length(pks0)
        noisex4(locs0(i)-round(w0/2) : locs0(i)+round(w0/2)  )=1;
    end
    
    %quartiles on raw signal
    %noisex5 =  isoutlier(dat.csc, 'percentiles',[5 95]  );
    
    noisex =   noisex0 | noisex1 | noisex2 | noisex3  | noisex4; % | noisex5; 
    
    
    %% exclude samples above SD threshold - excluding previously identified noise
    zcsc=sw_zscore(dat.csc,2, noisex);
    noisesd = (abs(zcsc)>nthreshold);
    
    %% combine all detections
    noisex =   noisex | noisesd; 
    
    %% get start and stop indices for noise periods
    noisex(1) =0;
    noisex(end) =0;
    nstarti=[];
    
    % updated to use findpeaks in logical vector, UB 04/05/2020
    [pks,locs,w] = findpeaks(double(noisex));
    
    for i=1:length(pks)
        nstarti(i) = locs(i) -1;
        nstopi(i)=  locs(i) + w(i);
    end
       
    % % check in plot
    %%
    
    cm= colormap("haline");
    colormap((cm));
    
    
    
    fh =figure(100);
    set(fh,  'position',[  50      400       1600        600],'name', 'Simple noise rejection','color','w');
    ah1= subplot(311);
    stairs (dat.ts, (dat.scoring.cont),'k');
    set(ah1, 'box','off');
    axis tight;
    title( dat.ch_list{1}, 'FontSize',18)
    
    ah2 = subplot(312);
    plot(dat.ts,zcsc ,'.k')
    hold on 
    plot(dat.ts(noisex), zcsc (noisex),'.', 'color', cm(end-5,:))
    plot(dat.ts(noisesd), zcsc(noisesd),'.', 'color', cm(end-5,:))
    
    plot(dat.ts(locs-1), zcsc (locs-1),'<','markersize',5, 'color', cm(end,:))
    plot(dat.ts(locs+w), zcsc (locs+w),'>', 'markersize',5, 'color', cm(end,:))
    hold off
    axis tight
    
    
    
    ah3 = subplot(313);
    
    imagesc(dat.ts, ones(size(noisex)), noisex)
    axis tight
    
    % ah3 = subplot(414);
    % colormap("gray")
    % imagesc(dat.ts, noisesd)
    % axis tight
    
    
    linkaxes([ah1 ah2 ah3],'x')
    
    %nswin=round(win*dat.fs);
    if any(noisex)
            %% add noise window around existing detections
            if ~isempty(nstarti)
                for i=1:length(nstarti)
                    tmp1 = nstarti(i) - nswin;
                    if tmp1<1, tmp1=1; end
            
            
                    tmp2=nstopi(i);
                    tmp2=tmp2 + nswin;
                    if tmp2>length(zcsc), tmp2=length(zcsc); end
                    noisex(tmp1:tmp2)=1;
    
                   subplot(313);
                   
                   imagesc(dat.ts, ones(size(noisex)), noisex)
                   axis tight
            
                end
            end
            
            % use findpeaks in new logical vector
            if noisex(1)==1, noisex(1)=0; end; %to detect noise at the beginning
            if noisex(end)==1, noisex(end)=0; end; %to detect noise at the end
            [pks,locs,w] = findpeaks(double(noisex));
            
            for i=1:length(pks)
                nstart2(i) = locs(i) -1;
                nstop2(i)=  locs(i) + w(i);
            end
            %%
    
    
            %% review noise manually
        
            if isfield(opt, 'manualnoisecheck') && opt.manualnoisecheck
                % manual review of detected noise
                
        
                fh = figure(2);
                clf;
                set(gcf,'position',[ 100        600         523         283], 'name', 'Simple noise rejection')
                plot(dat.ts,zcsc,'k')
                
                hold on
                plot(dat.ts(noisex),zcsc(noisex),'b.')
                plot(dat.ts(nstart2),zcsc(nstart2),'go')
                plot(dat.ts(nstop2),zcsc(nstop2),'ro')
                hold off
                formatfig
                title('   sw > Press any key to view detected noise epochs!')
                for j=1:length(nstart2)
        
                    set(gca,'xlim', [dat.ts(nstart2(j))-nswin*2 dat.ts(nstop2(j))+nswin*2])
                    resp{j} = input ( '   sw > include selection as noise [y/n] > ','s');
        
                end    
                %% remove unwanted noise epochs
                k=strcmpi(resp,'n');
                nstart2(k)=[];nstop2(k)=[];
                close(fh);
            end   
        
       
     
            %% generate final noise struct
            %% clear up redundant noise epochs
            
    
            
            for j=1:length(nstart2)
                noise(j).ind=nstart2(j) :  nstop2(j);
                noise(j).startind=nstart2(j) ;
                noise(j).stopind=nstop2(j);
    
                noise(j).ts_start=dat.ts( nstart2(j) );
                noise(j).ts_stop=dat.ts( nstop2(j) );   
    
    
    
    
            end
            
           
            fprintf('   sw > %d noise episodes excluded \n',  length(noise) )
            fh=figure(100);
            subplot(312)
            %set(gcf,'position',[19         734        1100         253], 'name', 'Final noise rejection')
            plot(dat.ts,dat.csc,'k')
            hold on
            noiseindall=[noise.ind];
            plot(dat.ts(noiseindall),dat.csc(noiseindall),'.', 'color',cm(end,:))
            plot(dat.ts(nstart2),dat.csc(nstart2),'>', 'color',cm(1,:))
            plot(dat.ts(nstop2),dat.csc(nstop2),'<','color',cm(1,:))
            hold off
            axis tight
            %formatfig
            % pause(1)
            %close (fh) 
            
            %% experimental:
            % set noise epochs to zero in signal 
            %dat.csc(noiseindall)=0;
            % not good sets off the filters, SSA & subtract noise components?
            
            %%        
            %         for j=1:length(nstarti)
            %             title([ ' noise epoch #' num2str(j)] )
            %             set(gca,'xlim', [dat.ts(nstopi(j))-win dat.ts(nstopi(j))+win])
            %             %resp{j} = input ( '    > include selection as noise [y/n] > ','s');
            %             pause(0.2)
            % 
            %         end    
            %         close(figure(1));
    
          %print ([opt.pat opt.fn '_' opt.detect '.pdf'],'-dpdf','-painters')
         if isfield (opt,'resultsdn')
             dnprnt=opt.resultsdn;
         else
             dnprnt=opt.pat;
         end
         
         if  isfield (dat, 'ch_list')
             fnprnt= [ dnprnt opt.fn '_' dat.ch_list{1} '_noisedetect'];
             
         else
             fnprnt=[ dnprnt opt.fn '_' opt.detect ];
             
         end
         
         if  isfield (opt, 'suffix')
             fnprnt= [ fnprnt '_' opt.suffix ];
             
         end
         
         
         %savefig ([fnprnt '.fig'])
   
         set (gcf,'PaperOrientation','landscape');
         cdata = print('-RGBImage');
         imwrite(cdata, [fnprnt '.tif'], 'Resolution',1200);
         % save to pdf file for later pdf combination 
         %print ([fnprnt '.pdf'],'-dpdf','-bestfit')
         
        
    else
        
        
        fprintf('   sw > no noise detected at current threshold = %d \n', nthreshold )
        noise.ind=[];
    end
    
    
    
    % save to re-use
    
    
    save (fnsv,'noise')
end

dat.noise = noise;

%close all