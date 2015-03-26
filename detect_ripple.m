function [rip,cscx,csc,cts]=detect_ripple(env,opt)
%% ------------------------------------------------------------------------
%  [rip,cscx,csc,cts]=detect_ripple(fn0,opt)
%
% A function to detect ripple events in a lfp trace. 
%
% The input signal is zscored (mean removed, divided by sd),
% rectified, an envelope fitted (spline) and canditate events are detected
% by using a hard threshold (the detection limit).
% Candidate events are then tested if they comply with criteria set in the
% options structure and then added to a final set of events.
% The results are saved as a matlab file [fn0 '_ripple_res.mat'] in the
% source directory of the data file for further analysis.
% 
% There are two modes available:
%  - opt.verbose=1; verbose mode allows the step by step 
%                   inspection of every single detection 
%                   with detailed command line output on detected events
%
%  - opt.verbose=0; automatic mode, runs the whole detection without user
%                   interaction, only presents a summary figure at the end
%                   (if selected)
%
% inputs: 
%   - fn0: either string argument with filename incl path
%          eg : fn0='E:\data\xyz.ncs'
%          or structure array with signal and timestamps and smapling freq  
%
%
%   - opt: structure array with options:
%             opt.filetype: filetype of raw data file:
%                   can be: 'ncs'  - cheetah (default)
%                           'mat'  - ML files > format?
%                           'abf2' - abf2 file 
%                  eg > opt.filetype='ncs';

%             opt.verbose: activate verbose mode, plot every rippel detection
%                  eg > opt.verbose=1;
%
%             opt.minlen: min length of a ripple in seconds
%                  eg > opt.minlen=0.015;   
%
%             opt.maxlen: maximum length of a ripple in seconds
%                  eg > opt.maxlen=0.300; 
%
%             opt.mingap: minimum gap for ripples to be considered separate events
%                  eg > opt.mingap=0.010; 
%
%             opt.minamp: minimum amplitude for a ripple event in uV
%                  eg > opt.minamp=50;
%
%             opt.detectlim: detection limit in signal standard deviation
%                  eg > opt.detectlim=3.5;

%             opt.startendlim: local limit for for start end times in signal standard deviation                            
%                   eg >  opt.startendlim=2; 
%             
%             opt.load=0; if the script has run once before, it will save
%             the filtered downsampled trace in the source directory, ste
%             thsi option to 1 for loading teh previously filtered and
%             downsampled trace.
%                   eg > opt.load=0;
%
%             opt.reFs: target sampling Frequency for resampling
%                   eg > opt.reFs=1000: 
%
%
%             opt.plt: set to 1 for displaying and printing summary plot of results
%                   eg > opt.plt=1;
       
% 
% 0.2  Feb 2013
% 0.1 Nov 2010
% Ullrich Bartsch, University of Bristol
%--------------------------------------------------------------------------




%%
[pat, fn, ext] = fileparts(fn0) ;%% add direct data input mode? 
pat=[pat '\'];

%check options  set to standard values if not set:
opts0 =    {'verbose',   0;           % vorbose off
            'load',      0;           % don't load previouslly rectified raw data
            'reFs',      1000;        % sampling rate to resample to
            'filetype',  'ncs';       % expect ncs file
            'filterband',[120 250];   % bandpass filter
            'plt',       1;           % generate summary figure and print pdf
            'minlen',    0.015;       % min length of ripple in sec
            'maxlen',    0.500;       % max length of ripple in sec
            'mingap',    0.100;       % min gap to seperate ripples
            'detectlim', 3.5 ;        % detection limit in signal sd
            'startendlim', 2;         % start/end limit for start/end times in signal sd
            'noiselim',   50;         % exclude all signal with sd >= noiselim  
            'smoothenv', [0 0];};     % apply moving_average to power envelope
                 
for i=1:length(opts0)
    if ~(isfield(opt ,opts0{i,1}))
        opt = setfield(opt, opts0{i,1} , opts0{i,2});
        disp([ '   > field opt.' opts0{i,1} ' not set! Using standard value: ' num2str(opts0{i,2})])
    end
end
% opt.ts has to have values    
if isfield(opt,'ts') && isempty(opt.ts)
   error ('opt.ts must not be empty!' );
end

%% --------------------------------------------------------------------------
% prepare data
warning off all
% load saved rectified data?
if opt.load && exist([pat fn  '_ripple.mat'],'file') ==2
   
    msg0=['Loading ' pat fn  '_ripple.mat'] ;
    mh = waitbar(0,msg0,'name', 'Ripple detection 0.2 beta');
    load ([pat fn '_ripple.mat']);
    waitbar(1,mh,'Done');
else
    
%     % load data> moved to detect_load_LFP
%     msg0='Loading, filtering and rectifying data! This may take some time! Patience is a virtue they say...';
%     mh = waitbar(0,msg0,'name', 'Ripple detection 0.1 alpha') ;drawnow;
%     
%     switch opt.filetype
%         case 'mat'
%             data=load ([pat fn ext]);
%             name= fieldnames(data);
%             data=getfield(data,name{1});
%             csc0=data.values*data.scale*1e6;
%             cts=data.times;
%             cFs=1/data.interval;
%         case 'abf'    
%             [d,si]=abfload([pt fn ext]);
%             
%             cFs=round(1/si*1e6);
%             cts=0:si:(length(d)*si)-1;
%         case 'abf2'
%             [csc,cts,cFs] = axon_get_cont_data([pat fn ext]);
%             
%         case 'ncs'
%             if isfield(opt,'ts')
%                [csc0,cts,cFs,props] = load_csc([pat fn ext],'ts',opt.ts);
%             else
%                [csc0,cts,cFs,props] = load_csc([pat fn ext],'all');
%             end
%          
%     end
%     %[csc0,cts,cFs,props] = load_csc([pat fn ext],'ind',[0 1e6;]);

   

    
    waitbar(1/5,mh,msg0); drawnow;
    [csc.raw,cts,cFs]=resample_eeg(csc0,cts,cFs,opt.reFs); 
    csc0=[];
    waitbar(2/5,mh,msg0); drawnow;
    csc.z=zscore(csc.raw); 

    %rectify
    [cscx]=rectify_eeg(csc.raw,cFs,opt.filterband,1);
    waitbar(3/5,mh,msg0) ;drawnow;
    
    %get envelope 
    % hilbert ransform
    % hh=abs(hilbert(cscx.z));
    
    %spline fit to peaks
    [mx,ind] = findpeaks(cscx.rz); 
    mx2=spline(cts(ind),mx,cts); % spline envelope
   
    if opt.smoothenv(1)
        mx2=moving_average(mx2,opt.smoothenv(2)*cFs);
    end
    
    waitbar(4/5,mh,msg0); drawnow;
    save ([pat fn '_ripple.mat'], 'cscx', 'mx','mx2','csc','cts','cFs');
    waitbar(1,mh,['Saved filtered data to ' pat fn '_ripple.mat']);
    drawnow;
    
    
end
%close(mh)




%% --------------------------------------------------------------------------
% ripple detection
sethrwin=locthrwin*cFs; 
% create a noise mask from very high sd epochs in raw data
isnoise=find((csc.z>opt.noiselim)); 

% detect threshold crossings:
start_ind=find(mx2(1:end-1)<opt.detectlim & mx2(2:end)>opt.detectlim );
stop_ind=find(mx2(1:end-1)>opt.detectlim & mx2(2:end)<opt.detectlim  );

while stop_ind(1)< start_ind(1); stop_ind(1)=[]; end;
while start_ind(end)>stop_ind(end); start_ind(end)=[]; end;

%opt.verbose=1;
if opt.verbose
    close (mh)
    figure(1)
    clf
    plot(cts,cscx.rz,'k')
    hold on
    plot(cts,csc.z+30,'color',[.9 .9 .9],'linewidth', 2);
    plot(cts,cscx.fz+20,'color',[.7 .7 .7],'linewidth', 2);
    plot(cts,mx2,'k.');
    plot(cts,ones(size(cts))*(opt.detectlim),'r','linewidth',2)
    plot(cts(start_ind),mx2(start_ind),'go');
    plot(cts(stop_ind),mx2(stop_ind),'bo');
    hold off
    disp('##########################################################################')
    disp('                   Ripple detection: Verbose mode!'  )
    disp('##########################################################################')
    disp(' ')
    disp('                    Hit any key to step through!')
    disp(' ')
end


i=1;%threshold crossing count  
j=1;%final event count
 
max_n=length(start_ind);
tmp=zeros(size(length(start_ind),2));

%% % lets check them out
while i<length(start_ind)-1 
    
    ii=0;% check future event count
    detect=0; %flag
    %calc some tmp measures 
    rip_len=cts(stop_ind(i))-cts(start_ind(i));
    rip_gap=cts(start_ind(i+1))-cts(stop_ind(i));

    
    if opt.verbose % disp some info on timing 
        fprintf ('  >  threshold crossing #%g:   ts %g, length %g, gap %g\n',i, cts(start_ind(i)), rip_len, rip_gap);
        %disp (['crossing ' num2str([ i  start_ind(i) stop_ind(i) rip_len rip_gap    ] ) ]);
        hold on
        plot(cts(start_ind(i):stop_ind(i)),cscx.rz(start_ind(i):stop_ind(i)),'r');
        hold off
        axis ([cts(start_ind(i))-pltwin,cts(stop_ind(i))+pltwin,-2 40])
        pause
    end
    
   
    
    %  check event length and timing
    if  (rip_len>=opt.minlen) && (rip_len<=opt.maxlen)
        if opt.verbose; disp([  '   > minlength! '] ); end
        
        tmp(j,1)=start_ind(i);
        tmp(j,2)=stop_ind(i);
        
        % are there other events close by?
        
        while  (cts(start_ind(i+ii+1)) - cts(stop_ind(i+ii)) <= opt.mingap) && (i+ii+1 <= max_n)             
            gap0=cts(start_ind(i+ii+1)) - cts(stop_ind(i+ii));
            if opt.verbose
                %disp( [ '   ' ] )
                fprintf ('  >  next crossing #%g < mingap:  gap %g\n',i+ii+1, gap0);
            end
            tmp(j,2)=stop_ind(i+ii+1); % replace stop_ind with current ind
            ii=ii+1;                   % check the next one
%             if (i+ii+1)>length(start_ind) % do we need this?
%                 break
%             end
        end
        detect=1;
          
        
         rip_gap=cts(start_ind(i+1))-cts(stop_ind(i));
    % event is too short but next event is close by:
    elseif (rip_len<opt.minlen) && (rip_gap <= opt.mingap) && (i+1 <= max_n)
        
        if opt.verbose ; 
            fprintf ('  >  event is below min length, but next crossing #%g < mingap:  gap %g\n',i+ii+1, gap0);
        end
        
        tmp(j,1)=start_ind(i);
        tmp(j,2)=stop_ind(i);
        
        
        % check on all up-coming events if they are closer than min gap
        while  (cts(start_ind(i+ii+1)) - cts(stop_ind(i+ii)) < opt.mingap) && (i+ii+1 < max_n-2)  % more than one event close by?
            gapn=cts(start_ind(i+ii+1))-cts(stop_ind(i+ii));
            lenn= cts(stop_ind(i+ii+1))-cts(start_ind(i+ii+1));
            if opt.verbose && ii>0
                fprintf ('   ''->  next crossing #%g < mingap:  gap %g,  length %g \n',i+ii+1, gapn,lenn);
            end          
            tmp(j,2)=stop_ind(i+ii+1);
            ii=ii+1;
        end
    
        if        ((cts(tmp(j,2)) - cts(tmp(j,1))) >= opt.minlen)... % is the final event long enough but not too long?
               && ((cts(tmp(j,2)) - cts(tmp(j,1))) <= opt.maxlen)...
                         
            detect=1;
        else  
            detect=0;
            tmp(j,:)=[];
            i=i+1;
        end
       
    else
         i=i+1;
    end
 
%% check if any of this is in noise 
   if detect && ismember(tmp(j,:),isnoise)
       detect=0;
       tmp(j,:)=[];
       i=i+1;
   end 
  
%% check event amplitude
    if detect

          %compute simple max min amplitude
            [mx0,mxk0]=max( cscx.fz(tmp(j,1):tmp(j,2)) );
            [mn0,mnk0]=min( cscx.fz(tmp(j,1):tmp(j,2)) );
            amp0=sqrt(( mx0 - mn0 )^2 );
            % disp ([ amp0 amp0*cscx.fzstd])
            if  (amp0*cscx.fzstd>opt.minamp) && (amp0*cscx.fzstd<opt.maxamp) && (amp0<opt.noiselim)

                i=i+ii+1;
                j=j+1;
                detect=1;
            else
                detect=0;
                tmp(j,:)=[];
                i=i+1;

            end

    end   
    
    %% we like what we got, make it so  % check if new start/stop times do not include other detections?  
    if detect
        jj=j-1;% look at the current detection
        
        istart0=tmp(jj,1);
        %local threshold  local threshold window
        k1=[];
        if istart0>sethrwin %min sethrwin samples from start
            k1=find( mx2(istart0-sethrwin:istart0-1)<opt.startendlim &  mx2(istart0-sethrwin-1:istart0)>opt.startendlim, 1,'last' );
        end       
        if ~isempty(k1)
           istart(jj)=istart0-(sethrwin-max(k1));
        else
           if opt.verbose, disp('  > no local start threshold found'), end
           istart(jj)=istart0;
        end
             
        istop0=tmp(jj,2);
        k2=[];     
        k2=find( mx2( istop0 : istop0+sethrwin-1 )>opt.startendlim &  mx2( istop0+1 : istop0+sethrwin )<opt.startendlim ,1,'first');
        if ~isempty(k2)
            istop(jj)=min(k2)-1+istop0;
        else
            if opt.verbose, disp('  > no local stop threshold found'), end
            istop(jj)=istop0;
        end
   
        % all local maxima & minima
        [mx0,mxk0]=findpeaks(  cscx.f(istart(jj):istop(jj)) );
        [mn0,mnk0]=findpeaks( -cscx.f(istart(jj):istop(jj)) );
      
        indallmax=istart(jj)+mxk0-1;
        indallmin=istart(jj)+mnk0-1;
          
        % absoulute local maximum & minimum
        [mmx,mmxk]=max(mx0);
        [mmn,mmnk]=max(mn0);
           
        indabsmax=istart(jj)+mxk0(mmxk)-1;
        indabsmin=istart(jj)+mnk0(mmnk)-1;
        
        rip(jj).tsstart=cts(istart(jj));
        rip(jj).tsstop=cts(istop(jj));
        
        rip(jj).tsabsmax=cts(indabsmax);
        rip(jj).tsabsmin=cts(indabsmin);
        
        rip(jj).tsallmax=cts(indallmax);
        rip(jj).tsallmin=cts(indallmin);
        
        amp1=abs(cscx.f(indabsmax)) + abs(cscx.f(indabsmin));
        %compare values!
       
        
        rip(jj).amplitude=amp0*cscx.fzstd; %
        rip(jj).length=cts(istop)-cts(istart);       
        rip(jj).freq=1/mean(diff(cts(indallmax)));
        
        %rip(jj).instamp=abs (cscx.hil(rip(jj).indstart : rip(jj).indstop));
        %rip(jj).instfreq=(cscx.instf(rip(jj).indstart : rip(jj).indstop));


        if opt.verbose==1 
            
            disp([amp0*cscx.fzstd amp1])
            
            figure(1)
            hold on      
            axis ([cts(istart(jj))-pltwin,cts(istop(jj))+pltwin,-2 40])
     
            plot(cts(istart(jj):istop(jj)) , cscx.rz(istart(jj):istop(jj)) ,'b');
            plot(cts(istart(jj):istop(jj)) , csc.z(istart(jj):istop(jj))+30,'b');
            plot(cts(istart(jj):istop(jj)) , cscx.fz(istart(jj):istop(jj))+20,'b');
            
            plot(cts(istart(jj)),mx2(istart(jj)),'g+');
            plot(cts(istop(jj)),mx2(istop(jj)),'b+');

            plot(cts(indallmax),cscx.fz(indallmax)+20,'yO');
            plot(cts(indallmin),cscx.fz(indallmin)+20,'mO');

            plot(cts(indabsmax),cscx.fz(indabsmax)+20,'r>');
            plot(cts(indabsmin),cscx.fz(indabsmin)+20,'b<');
            
            hold off
            disp('---')
            fprintf ('   > final ripple event #%g: amp %g, len %g, freq %g \n',jj,  rip(jj).amplitude , rip(jj).length, rip(jj).freq);
            %disp(['final ' num2str([ jj tmp2(jj,:)]) ] ) 
            disp('---') 
            
            pause

        end
       
    end
    if ~opt.verbose
        %waitbar(i/max_n,mh,['Checked ' num2str(i) ' of ' num2str(max_n) ' threshold crossings!  Press Ctrl-C to interrupt.'])
        progressbar(i/(max_n+20))
    end
end

if ~opt.verbose
%waitbar(i/max_n,mh,['Detected ' num2str(jj) ' ripples out of ' num2str(max_n) ' threshold crossings!  Thank you and good night!'])
progressbar(1)
pause(2)
%close (mh)
end     



% final bits of analysis---------------------------------------------------
% distribution of values:
allres.len=histc([rip.length],allres.lenbin);
allres.mlen=mean([rip.length]);
allres.stdlen=std([rip.length]);

allres.freq=histc([rip.freq],allres.freqbin);
allres.mfreq=mean([rip.freq]);
allres.stdfreq=std([rip.freq]);

allres.amp=histc([rip.amplitude],allres.ampbin);
allres.mamp=mean([rip.amplitude]);
allres.stdamp=std([rip.amplitude]);


% ripple props over time (10 sec bins)
%disp('Hist')
allres.tsbin=[cts(1):20:cts(end)];
[allres.c_time,allres.ind_time]=histc([rip.tsstart],allres.tsbin);

for i=1:length(allres.tsbin)
    if allres.c_time(i)>0
        allres.amp_time(i)=mean([rip([allres.ind_time]==i).amplitude]);
        allres.len_time(i)=mean([rip([allres.ind_time]==i).length]);
        allres.freq_time(i)=mean([rip([allres.ind_time]==i).freq]);
    else
        allres.amp_time(i)=0;
        allres.len_time(i)=0;
        allres.freq_time(i)=0;
    end
end
win=5;
 [allres.avc] = moving_average(allres.c_time,win,2);
 [allres.avamp] = moving_average(allres.amp_time,win,2);
 [allres.avlen] = moving_average(allres.len_time,win,2);
 [allres.avfreq] = moving_average(allres.freq_time,win,2);
 
% wave triggered average of 50 high amp events;
%disp('STA')
allamps=[rip.amplitude];
alltsabs=[rip.tsabsmax];
[dum,ind]=sort(allamps,'descend');
[allres.sta_s,allres.sta_t,allres.sta_E] = sta(alltsabs(ind(1:50)) ,cscx.f, cts,'n',[],[],[-0.05 0.05],1);



%plot the results

if opt.plt
    fh=figure(1);
    clf
    set(fh,'name', ' Ripple extraction, summary of results','color','w','PaperPositionMode','auto', 'position',[100 100 600 800])
    subplot(5,2, 1:2)
    plot([0 1],[0 1],'w.');
    set(gca, 'box', 'off', 'xcolor', 'w' , 'ycolor' ,'w','xlim',[0 1])%,...
      %'xtick',[],'ytick',[],'outerposition',proppos);
    xpos=0.01; xpos2=0.5; xpos3=0.8;
    %xpos2=0.5;
    fontnm='FixedWidth';
    text(xpos,1.3, 'Ripples' , 'fontsize',14,'FontName',fontnm)
    text(xpos,1, [ pat fn ext ], 'fontsize',12,'FontName',fontnm)
    text(xpos,0.8, ['Detected: ' num2str(size(rip,2)), ' Ripple events in ' num2str(length(cts)/cFs/60) ' mins' ...
                    ' = ' num2str(size(rip,2)/(length(cts)/cFs)) ' Hz ' ], 'fontsize',10,'FontName',fontnm)
    
    text(xpos,0.6, ['mean length: ' num2str(allres.mlen*1000), ' ms' ], 'fontsize',10,'FontName',fontnm)
    text(xpos2,0.6, ['mean amp: ' num2str(allres.mamp), ' uV' ], 'fontsize',10,'FontName',fontnm)
    text(xpos,0.4, ['mean freq: ' num2str(allres.mfreq), ' Hz' ], 'fontsize',10,'FontName',fontnm)
    %text(xpos,0.8, ['      ' fstr.day ' at ' fstr.time ], 'fontsize',14,'FontName',fntstr)

    h=subplot(5,2,3:4);
    plot((cts-cts(1))/60,csc.raw,'k');
   
    hold on
    plot((cts([rip.indabsmax])-cts(1))/60,csc.raw([rip.indabsmax]),'*r');
    hold off
    axis tight
    ylabel('uV')
    box off
    set(h,'xticklabel',[],'TickDir','out', 'xcolor','w')
    
    
    
    h=subplot(5,2,5:6);
    plot((allres.tsbin-cts(1))/60,zscore(allres.avc),'k'); hold on
    plot((allres.tsbin-cts(1))/60,zscore(allres.avamp),'b');
    plot((allres.tsbin-cts(1))/60,zscore(allres.avlen),'r');
    plot((allres.tsbin-cts(1))/60,zscore(allres.avfreq),'g');
    hold off
    axis tight
    box off
    legend({'# events', 'Amplitude','Lengths','Frequency'},'FontSize',7,...
            'position',[  0.759  0.761        0.171     0.079])  
    xlabel('Time(min)')
    ylabel('z-score')
    set(h,'TickDir','out');
    set(h, 'position',[0.13    0.49  0.775  0.124]);
    
    
    subplot(5,2,7)
    plot(allres.sta_t,allres.sta_s,'r')
    title('Wave triggered average')
    axis([-0.05 0.05 -500 500]);
    box off
    
     
     subplot(5,2,8)
     line([ allres.mfreq allres.mfreq],[ 0 max(allres.freq)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(allres.freqbin,allres.freq,'k', 'barwidth',1)
     hold off
     axis([ 120 250 0 max(allres.freq)+5])
     title ('Frequency distribution')
     xlabel('Hz')

    
     subplot(5,2,9)
     line([ allres.mamp allres.mamp],[ 0 max(allres.amp)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(allres.ampbin,allres.amp,'k', 'barwidth',1)
     hold off
     axis([ 0 400 0 max(allres.amp)+5])
     title ('Amplitude distribution')
     xlabel('uV')


     subplot(5,2,10)
     line([ allres.mlen allres.mlen],[ 0 max(allres.len)+5],'color',[1 0 0] ,'linewidth',2)
     hold on 
     bar(allres.lenbin,allres.len,'k','barwidth',1)
     hold off
     axis([ 0 0.2 0 max(allres.len)+5])
     title ('Length distribution')
     
     
     print ('-dpdf','-painters' ,[pat fn '_ripple.pdf'])
     disp(['  > created '  pat fn '_ripple.pdf'])
end
save ([pat fn '_ripple_res.mat'], 'rip', 'allres');
warning on all
