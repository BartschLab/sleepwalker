function [delta]=sw_detect_delta(dat,opt)
% function to detect delta waves in lfp:
% inputs: 
%   - fn0: string argument with filename incl path
%       eg : fn0='E:\data\xyz.ncs'
%   - opt: structure array with options:
%             opt.filetype: filetype of raw data file:
%                   can be: 'ncs'  - cheetah (default)
%                           'mat'  - ML files from spike2, Keith
%                           'abf2' - abf2 file Randall lab   
%                  eg > opt.filetype='ncs';
%             opt.verbose: activate verbose mode, plot every single slow
%             wave
%             detection + walk through
%                  eg > opt.verbose=1;
%
%             opt.minlen: min length of a spindle in seconds
%                  eg > opt.minlen=0.1;   
%
%             opt.mingap: minimum gap for spindles to be considered separate events
%                  eg > opt.mingap=0.010; 
%
%             opt.detectlim: detection limit in signal STD
%                  eg > opt.detectlim=4;
%
%             opt.startendlim: local limit for for start end times in signal STD                            
%                   eg >  opt.startendlim=2; 
%             
%             opt.load: if the script has run once before, it will save
%             the filtered downsampled trace in the source directory. set
%             this option to 1 for loading the previously filtered and
%             downsampled trace, 0 for using the original data
%                   eg > opt.load=1;
%
%             opt.reFs: target sampling Frequency for resampling
%                   eg > opt.reFs=600: 
%
%
%             opt.plt: set to 1 for displaying summary plot of results
%                   eg > opt.plt=1;
       
% 0.2 Feb 2015 : sw version, beta
% 0.1 Nov 2010 alpha
% Ullrich Bartsch, University of Bristol
%--------------------------------------------------------------------------

%to do:
% extract slope from waveforms, set artefact detection levels
% add default settings
% check input options

% 
% 
% cols=['bbgyyr'];
% 
% %--------------------------------------------------------------------------
% % prepare data
% % data saved?
% warning off all
% if  opt.load && exist([pat fn  '_delta.mat'],'file') ==2
%     % exist file?
%     
%     msg0=['Loading data from ' pat fn  '_delta.mat'] ;
%     mh = waitbar(0,msg0,'name', 'Delta wave detection 0.1 alpha');
%     load ([pat fn '_delta.mat']);
%     waitbar(1,mh,'Done');
%     
% else
%     % check for length of data
%     % chop up?
%     %[dat.ts,csc,dat.fs,props] = load_csc([pat fn],'props');
%     msg0='Loading, filtering and rectifying data! This may take some time! Patience is a virtue they say...';
%     mh = waitbar(0,msg0,'name', 'Delta detection 0.1 alpha') ;drawnow;
%    
% %     if opt.lilly
% %         data=load ([pat fn ext]);
% %         name= fieldnames(data);
% %         data=getfield(data,name{1});
% %         csc0=data.values*data.scale*1e6;
% %         dat.ts=data.times;
% %         dat.fs=1/data.interval;
% %     else
% %         
% %         if opt.load==0 && isfield(opt,'ts')
% %             [csc0,dat.ts,dat.fs,props] = load_csc([pat fn ext],'ts',opt.ts);
% %         else
% %             [csc0,dat.ts,dat.fs,props] = load_csc([pat fn ext],'all');
% %         end
% %     end
%      if ~isfield(opt,'filetype')
%          opt.filetype='ncs';
%      end
%      
%      switch opt.filetype
%         case 'mat'
%             load ([pat fn ext]);
%             csc0=csc0*100;
%             
%         case 'abf'    
%             [d,si]=abfload([pat fn ext]);
%             
%             dat.fs=round(1/si*1e6);
%             dat.ts=0:si:(length(d)*si)-1;
%         case 'abf2'
%             [csc,dat.ts,dat.fs] = axon_get_cont_data([pat fn ext]);
%             
%         case 'ncs'
%             
%              if isfield(opt,'ts')
%                 [csc0,dat.ts,dat.fs,props] = load_csc([pat fn ext],'ts',opt.ts);
%              else
%                 [csc0,dat.ts,dat.fs,props] = load_csc([pat fn ext],'all');
%              end
%      end
%     
%     waitbar(1/5,mh,msg0); drawnow;
%     [dat.csc,dat.ts,dat.fs]=resample_eeg(csc0,dat.ts,dat.fs,opt.reFs); 
%     csc0=[];
%     waitbar(2/5,mh,msg0); drawnow;
%     dat.z=zscore(dat.csc);
%     
%     
%     
%     %rectify & filter
%     [cscx]=rectify_eeg(dat.csc,dat.fs,opt.filterband,1);
%     waitbar(3/5,mh,msg0) ;drawnow;
%     dat.env=cscx.fz;
%     
%     waitbar(4/5,mh,msg0) ;drawnow;
%    
%     %load MUA
%     % [sts, header] = load_ntt_all([pat opt.fnt]);
%     if isfield(opt,'tt')
%         S = load_t(pat,opt.tt,opt.units);
%     else 
%         S={};
%     end
%     
%     save ([pat fn '_delta.mat'], 'cscx', 'dat.env','dat.ts','dat.fs','csc','S');
%     waitbar(5/5,mh,['Saved filtered data to ' pat fn '_delta.mat']);drawnow;
%     
%     
% end
% warning on all
% 
% %plot(cts2,cscx.rect)


%--------------------------------------------------------------------------

cols=['bbgyyr'];
win0=round(dat.fs*1); %start detection window
win1=round(dat.fs*0.5); %
winchk=round(dat.fs*opt.mingap);

%disp(winchk)
% check for dimensionality, we want dat in a row vector
if size(dat.csc,1)>size(dat.csc,2) 
    dat.csc=dat.csc';
    dat.ts=dat.ts';
end


% delta detection
% find threshold crossings:
neg_ind=find(dat.env(1:end-1)>-opt.detectlim & dat.env(2:end)<-opt.detectlim);% find neg half waves
pos_ind=find(dat.env(1:end-1)<opt.detectlim & dat.env(2:end)>opt.detectlim);  % find pos half waves


% generate combined index vector and mark pos neg threshold cross

allind=[pos_ind neg_ind];
posneg=[ ones(1, length(pos_ind)) -ones(1,length(neg_ind)) ];

[allind, srti]=sort(allind);
posneg=posneg(srti);
max_n=length(allind);

% set count indices
j=1;
i=1;

% start with a set event number?
if opt.verbose && isfield(opt,'startind')
    j=opt.startind; i=opt.startind;
end


%if stop_ind(1)< start_ind(1); stop_ind(1)=[]; end;
%opt.verbose=1;
if opt.verbose
  
    % plot all data and candiate crossings in one figure
    figure(1)
    clf
    set(gcf,'color','w','position',[ 15       252         560         706])
    
    plot(dat.ts,dat.env,'k')
    hold on
    
%     % maybe spikes in stuct S from MClust
%     if ~isempty(S)
%     for k=1:length(S)
%         %S0 = S(ii).ts( S(ii).ts>opt.ts(1)/1e6 & S(ii).ts< opt.ts(2)/1e6 );
%         plot(S(k).ts,ones(length(S(k).ts) ,1)+15+k/2, '.k');
%     end
%     end
%     

    %plot(stsbin,zscore(c)+15,'g');
    plot(dat.ts,dat.z+10,'color','k');
    %plot(dat.ts,cscx.fz+20,'color',[.7 .7 .7]);
    plot(dat.ts,ones(size(dat.ts))*opt.detectlim,'r')
    plot(dat.ts,-ones(size(dat.ts))*opt.detectlim,'r')
    
    plot(dat.ts,ones(size(dat.ts))*opt.startendlim,'r--')
    plot(dat.ts,-ones(size(dat.ts))*opt.startendlim,'r--')
    
    
    %plot(dat.ts,dat.env,'r.');
    plot(dat.ts(allind),dat.env(allind),'bo');
    %plot(dat.ts(stop_ind),cscx.fz(stop_ind),'bo');
    
    formatfig
    hold off
    disp('##########################################################################')
    disp('                 Delta wave detection: Verbose mode!'  )
    disp('##########################################################################')
    disp(' ')
    disp('                    Hit any key to step through!')
    disp(' ')
else
     mh=waitbar(0,['Found ' num2str(max_n) ' threshold crossings! Computing delta properties now!']);
     pause(0.25)
     waitbar(0,mh,'Press Ctrl-C to interrupt. Set opt.verbose=1 to see individual detctions.' );

end



%tmp=zeros(size(length(allind),2));
% if ~opt.verbose
%     waitbar(0,mh,['Found ' num2str(max_n) ' threshold crossings! Computing delta wave properties now! Press Ctrl-C to interrupt. Set opt.verbose=1 to see individual detctions.']);
% end

if opt.startind~=1
    i=opt.startind;
else
    i=1;
end


while i<length(allind)-1
    
    
    
    
    
     if opt.verbose 
        disp(['checking threshold crossing: ' num2str(i) ]);
     end
    
     %% check for neighbouring half waves in a window of .5 sec ahead
   
     
%      ilook=0;
%      tgap=dat.ts(allind(i+ilook+ 1)) - dat.ts(stop_ind(i+ilook));     
%      while tgap<opt.mingap
%          %advance window to check for episodes
%                    
%               if opt.verbose
%                     disp(' next event closer than mingap!')
%                     hold on
%                     plot(dat.ts(allind(i+ilook)),dat.env(allind(i+ilook)),'m*');
% %                     if allind(ii)-winchk >1
% %                          axis ([dat.ts(allind(ii)-winchk) dat.ts(allind(k0)+winchk) -10 20])
% %                     else
% %                          axis ([dat.ts(1) dat.ts(allind(ii)+winchk) -10 20])
% %                     end
%                     hold off
%               end
%                          
%             %ii=ii+1; 
%             
%             ilook=ilook+1;
%             warning off all
%             %[p,kp0]=findpeaks(dat.env(allind(i):allind(ii)));
%             %[p,kp1]=findpeaks(-dat.env(allind(i):allind(ii)));
%             %kp=sort([kp1; kp0])
%            
%         
%     end
          
     
     
     k0=0; kp=[];    
     ii=i;
     
     
     while ~isempty(k0) 
         %advance window to check for episodes
          k0=find(allind >allind(ii) & allind <=allind(ii)+winchk,1,'first');
          
          
          if ~isempty(k0)
               
              if opt.verbose
                    fprintf ('  > event %d closer than mingap \n', k0)
                    
                    
                    hold on
                    plot(dat.ts(allind(k0)),dat.env(allind(k0)),'m*');
                    if allind(ii)-winchk >1
                         axis ([dat.ts(allind(ii)-winchk) dat.ts(allind(k0)+winchk) -10 20])
                    else
                         axis ([dat.ts(1) dat.ts(allind(ii)+winchk) -10 20])
                    end
                    hold off
              end
               
              
            ii=ii+1;
            warning off all
            %[p,kp0]=findpeaks(dat.env(allind(i):allind(ii)));
            %[p,kp1]=findpeaks(-dat.env(allind(i):allind(ii)));
            %kp=sort([kp1; kp0])
            
          end
        
    end
    %disp(['  > kp ' num2str(length(kp))])
    
    %% set type of detected delta waves
    
    if  ii>i+1 %&& length(kp)>=2 ;%delta wave episode 
            %disp('prelim  episode')
            tmp(1)=allind(i);
            episode_thresh=[allind(i:ii)];
            episode_posneg=[posneg(i:ii)];
            wavetype=3;
            i=i+(ii-i)+1;
           
    elseif ii==i+1 %&& length(kp)<2 %full wave
            % type
            % disp('prelim  full')
            wavetype=[posneg(i) - posneg(ii) ];
            tmp(1)=allind(i);
            tmp(2)=allind(ii);
            i=i+2;
               
    elseif ii==i;   %half wave
         %disp('prelim  half')
        wavetype=[posneg(i)]; 
        tmp(1)=allind(i);
        i=i+1;   
        
    else
        disp('uncategorised!')
    end
   
    
    
    
if  tmp(1)-win0<1
    viewstart=1;
else 
    viewstart=tmp(1)-win0;
    
end
    
    switch wavetype
        case -1  %% negative half-wave
            tmp(3)=next_peak( dat.env(viewstart:tmp(1)),tmp(1),'maxback'); % start 
            tmp(4)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1),'minfwd');  % min 
            tmp(6)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1) ,'maxfwd'); %end
            
            % calculate criteria 
            % amplitude:start to min
            amp= sqrt(  ( dat.env(tmp(4)) - dat.env(tmp(3)) )^2 )*dat.fzstd;
            dt= dat.ts(tmp(4))-dat.ts(tmp(3)); 
            len=dat.ts(tmp(6))-dat.ts(tmp(3));
            maxval=max (abs ( [max(dat.csc(tmp(3):tmp(6))) min(dat.csc(tmp(3):tmp(6))) ]) ) ;
         
  
           [maxsl,maxsli]=max_slope(dat.env(tmp(3):tmp(4))',dat.ts(tmp(3):tmp(4)),tmp(3),'down');
           
           %add length crit for all cases? 
  
            
        case 1   %% positive half-wave        
            tmp(3)=next_peak( dat.env(viewstart:tmp(1)),tmp(1),'minback'); % start 
            tmp(4)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1),'maxfwd');  % max
            tmp(6)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1) ,'minfwd'); %end
            dt= dat.ts(tmp(4))-dat.ts(tmp(3)); 
            len=dat.ts(tmp(6))-dat.ts(tmp(3));
            amp= sqrt(  ( dat.env(tmp(4)) - dat.env(tmp(3)) )^2 ) *dat.fzstd;
            maxval=max (abs ([ max(dat.csc(tmp(3):tmp(6))) min(dat.csc(tmp(3):tmp(6)))] ) );
            
%             dVdt=diff(dat.env(tmp(3):tmp(4))) /diff(dat.ts(tmp(3):tmp(4)));
%             [maxsl ,maxsli]=max(dVdt);maxsli=tmp(3)+maxsli-1;
            
           [maxsl,maxsli]=max_slope(dat.env(tmp(3):tmp(4))',dat.ts(tmp(3):tmp(4)),tmp(3),'up');
            
           
        case -2  %% negative-positive full-wave    
            tmp(3)=next_peak( dat.env(viewstart:tmp(1)),tmp(1),'maxback'); % start 
            tmp(4)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1),'minfwd');  % min 
            
            tmp(5)=next_peak( dat.env(tmp(2):tmp(2)+win0),tmp(2),'maxfwd');  % max
            tmp(6)=next_peak( dat.env(tmp(2):tmp(2)+win0),tmp(2) ,'minfwd'); %end
            
            amp0= sqrt(  ( dat.env(tmp(4)) - dat.env(tmp(3)) )^2 )*dat.fzstd;%amp start - min
            amp= sqrt(  ( dat.env(tmp(4)) - dat.env(tmp(5)) )^2 )*dat.fzstd;%amp min -max
            amp2= sqrt(  ( dat.env(tmp(5)) - dat.env(tmp(6)) )^2 )*dat.fzstd;%amp max-end
            
            len=dat.ts(tmp(6))-dat.ts(tmp(3));
            dt= dat.ts(tmp(5))-dat.ts(tmp(4)); 
            maxval=max (abs ([ max(dat.csc(tmp(3):tmp(6))) min(dat.csc(tmp(3):tmp(6)))]) );
            
            [maxsl,maxsli]=max_slope(dat.env(tmp(4):tmp(5))',dat.ts(tmp(4):tmp(5)),tmp(4),'up');
        case 2  %% positive-negative full-wave    
           
            tmp(3)=next_peak( dat.env(viewstart:tmp(1)),tmp(1),'minback'); % start 
            tmp(4)=next_peak( dat.env(tmp(1):tmp(1)+win0),tmp(1),'maxfwd');  % max
            
            tmp(5)=next_peak( dat.env(tmp(2):tmp(2)+win0),tmp(2),'minfwd');  % min
            tmp(6)=next_peak( dat.env(tmp(2):tmp(2)+win0),tmp(2) ,'maxfwd'); %end
           
            amp0= sqrt(  ( dat.env(tmp(4)) - dat.env(tmp(3)) )^2 )*dat.fzstd;
            amp= sqrt(  ( dat.env(tmp(5)) - dat.env(tmp(4)) )^2 )*dat.fzstd;
            amp2= sqrt(  ( dat.env(tmp(5)) - dat.env(tmp(6)) )^2 )*dat.fzstd;
            len=dat.ts(tmp(6))-dat.ts(tmp(3));
            maxval=max (abs ( [max(dat.csc(tmp(3):tmp(6))) min(dat.csc(tmp(3):tmp(6))) ]) );
            
            [maxsl,maxsli]=max_slope(dat.env(tmp(4):tmp(5))',dat.ts(tmp(4):tmp(5)),tmp(4),'down');
            
            dt= dat.ts(tmp(5))-dat.ts(tmp(4)); 
            
        case 0 %% douple dip: negative negative or positive positive
            %ignore??
            amp=0;
            len=0;
            
            
            
            
        case 3 %%delta wave episode
            %find start,end, peaks in between
            % need to check on length of window
            
            
            
            startthresh=min(episode_thresh);  
            
            %episode_posneg
            if episode_posneg(1) == -1 
                     episode_start=next_peak( dat.env(startthresh-win0:startthresh ),startthresh,'maxback'); % start 
            elseif episode_posneg(1) == 1 
                    episode_start=next_peak( dat.env(startthresh-win0:startthresh ),startthresh ,'minback'); % start 
            end
            
            
            endthresh=max(episode_thresh);
            if endthresh+win0 > length (dat.env)
                endthresh=length(dat.env)-win0;
            end
            
            if  episode_posneg(end) == -1 
                     episode_end=next_peak( dat.env(endthresh:endthresh+win0 ),endthresh ,'maxfwd'); % start 
            elseif  episode_posneg(end) ==  1  
                    episode_end=next_peak( dat.env(endthresh:endthresh+win0 ),endthresh ,'minfwd'); % start 
            end
            len=dat.ts(episode_end)-dat.ts(episode_start);
            %disp([dat.ts(episode_start) dat.ts(episode_end)]);
             maxval=max (abs ( [max(dat.csc(episode_start:episode_end)) min(dat.csc(episode_start:episode_end)) ]) );
             
            [ma,kma]=findpeaks(dat.env(episode_start:episode_end)'); %max
            [mi,kmi]=findpeaks(-dat.env(episode_start:episode_end)');%min 
            kpn=[ ones(size(kma)); (ones(size(kmi))-1) ];
            
            peaks=[ma; mi];
            km=[kma; kmi];
            
            [km,si]=sort(km);
            kpn=kpn(si);
            peaks=peaks(si);
           
            % max pos & neg amplitude
            [~,mai]=max(ma);
            [~,mii]=max(mi);
            
            episode_mmax=episode_start+kma(mai)-1;
            episode_mmin=episode_start+kmi(mii)-1;
          
            episode_allpeaks=episode_start+km-1;
            episode_posneg=episode_start+kpn-1;

            km=episode_start +km -1;
             % abs max
            [~,mma]=max(peaks);
            %disp([mma kpn(mma) ]);
            %disp(km)
            if mma==1
                amp=sqrt(  ( dat.env(episode_start) - dat.env(km(mma))).^2 )*dat.fzstd;
                indam(1)=episode_start;
                indam(2)=km(mma);
            elseif mma==length(km)
                amp=sqrt(  ( dat.env(km(mma)) - dat.env(episode_end)).^2 )*dat.fzstd; 
                indam(1)=episode_end;
                indam(2)=km(mma);
            elseif  mma<length(km) && kpn(mma)==1
                amp=sqrt(  ( dat.env(km(mma)) - dat.env(km(mma+1))).^2 )*dat.fzstd; 
                indam(1)=km(mma);
                indam(2)=km(mma+ 1);
            else
                amp=sqrt(  ( dat.env(km(mma-1)) - dat.env(km(mma))).^2 )*dat.fzstd; 
                indam(2)=km(mma-1);
                indam(1)=km(mma);
            end
            dtall=[]; ampall=[];
            for ai=1:length(km)-1
                dtall(ai)=  dat.ts(episode_allpeaks(ai+1))-dat.ts(episode_allpeaks(ai)); 
                ampall(ai)= sqrt(  ( dat.env(episode_allpeaks(ai+1)) - dat.env(episode_allpeaks(ai))) ^2 )*dat.fzstd;
            end
            dtm=mean(dtall);
            ampm=mean(ampall);
            
    end

               
  
    if opt.verbose 
        %disp(['check threshold crossing: ' num2str(i) ]);
        hold on 
        if abs(wavetype)==1 
            fprintf ('  >  half wave:       ts %g,  amp %g,  f %g  slope %g\n', dat.ts(tmp(3)), amp, 0.5/dt, maxsl);
            %disp([dat.ts(allind(i)) ])
            for k=[ 3 4 6]
                plot(dat.ts(tmp(k)),dat.env(tmp(k)),[cols(k) 'o']);
            end
            plot(dat.ts(tmp(3):tmp(6)),dat.env(tmp(3):tmp(6)),'r');
            plot(dat.ts(maxsli),dat.env(maxsli),'gx');
            axis ([dat.ts(tmp(3))-win1/dat.fs dat.ts(tmp(6))+win1/dat.fs -10 20])
        elseif abs(wavetype)==2
            fprintf ('  >  full wave:       ts %g,  amp %g,  f %g  \n', dat.ts(tmp(3)), amp, 0.5/dt);
            
            for k=2:6
                plot(dat.ts(tmp(k)),dat.env(tmp(k)),[cols(k) 'o']);
            end
            plot(dat.ts(tmp(3):tmp(6)),dat.env(tmp(3):tmp(6)),'r');
            plot(dat.ts(maxsli),dat.env(maxsli),'gx');
            axis ([dat.ts(tmp(3))-win1/dat.fs dat.ts(tmp(6))+win1/dat.fs -10 20])
        elseif abs(wavetype)==3
             %disp (['  > ' num2str(j) ' delta episode '  num2str( dat.ts(episode_start))  num2str(i-1), ] )  ;
             
             fprintf ('  >  delta episode:   ts %g,  amp %g,  f %g  \n', dat.ts(episode_start), amp,0.5/dtm);
             plot(dat.ts(episode_start:episode_end),dat.env(episode_start:episode_end),'r');
             plot(dat.ts(episode_allpeaks),dat.env(episode_allpeaks),'yo');
             plot(dat.ts(indam(1)), dat.env(indam(1)),'>g')
             plot(dat.ts(indam(2)), dat.env(indam(2)),'<g')
             plot(dat.ts(episode_mmax),dat.env(episode_mmax),'g+');
             plot(dat.ts(episode_mmin),dat.env(episode_mmin),'g+');
             
             axis ([dat.ts(episode_start)-win1/dat.fs dat.ts(episode_end)+win1/dat.fs -10 20])
        end
        hold off
    end 
           
    
   % check if criteria apply
   % added minlen 13/08/2012, UB
   
   
    if (amp>=opt.minamp) && (amp<opt.maxamp)  && (len>=opt.minlen)  && (len<=opt.maxlen) && ( tmp(1)-win0>0 ); 
        
        switch abs(wavetype)
            case {1,2}
                delta(j).type=wavetype;
                delta(j).freq=0.5/dt;
                if isnan (delta(j).freq) ; disp([j dt]); pause; end
                delta(j).amplitude=amp;
                delta(j).length=dat.ts(tmp(6))- dat.ts(tmp(3));
                
                delta(j).maxslope=maxsl;
                
                delta(j).indthresh=tmp(1);
                delta(j).indstart=tmp(3);
                delta(j).indpeak=tmp(4);
                delta(j).indstop=tmp(6);
                                
                delta(j).tsthresh=dat.ts(tmp(1));
                delta(j).tsstart=dat.ts(tmp(3));
                delta(j).tsstop=dat.ts(tmp(6));
                delta(j).tspeak=dat.ts(tmp(4));
                
%                 delta(j).fstd=cscx.fstd;
%                 delta(j).f=cscx.f(tmp(3):tmp(6));
%                 delta(j).raw=dat.csc(dat.csc(tmp(3):tmp(6));
%       
                if abs(wavetype)==2 
                    delta(j).ind_peak2=tmp(5);
                    delta(j).ts_peak2=dat.ts(tmp(5));
                end
                               
              case 3
                               
                delta(j).type=wavetype;
                delta(j).amplitude=amp;
                delta(j).freq=0.5/dtm;
                delta(j).length=dat.ts(episode_end)- dat.ts(episode_start);
                
                
                delta(j).ampall=ampall;
                delta(j).ampmean=ampm;
                delta(j).dtall=dtall;
                delta(j).dtmean=dtm;
                delta(j).posneg=episode_posneg;
                
                delta(j).ind_threshs=episode_thresh;
                delta(j).ind_peaks=episode_allpeaks;
                
                delta(j).indstart=episode_start;
                delta(j).indstop=episode_end;
                delta(j).indmax=episode_mmax;
                delta(j).indmin=episode_mmin;
                delta(j).indmaxpeak=km(mma);
                delta(j).indmaxpeakpn=km(mma);
                
                delta(j).tsthreshs=dat.ts(episode_thresh);
                delta(j).tspeaks=dat.ts(episode_allpeaks);
                delta(j).tspeak=dat.ts(episode_mmin);
                delta(j).tsstart=dat.ts(episode_start);
                delta(j).tsstop=dat.ts(episode_end);
                delta(j).tsmax=dat.ts(episode_mmax);
                delta(j).tsmin=dat.ts(episode_mmin);
                               
%                 delta(j).fstd=cscx.fstd;
%                 delta(j).f=cscx.f(episode_start:episode_end);
%                 delta(j).raw=dat.csc(episode_start:episode_end);  
                
        end       
                
                
   
    
        if opt.verbose 
             
            disp([  '     amplitude criteria fulfilled! '] ); 
            %disp (['crossing ' num2str([ i  allind(i)  ] ) ]);
            hold on 
            plot(dat.ts(delta(j).indstart:delta(j).indstop),dat.env(delta(j).indstart:delta(j).indstop),'g');

            hold off
            axis ([dat.ts(delta(j).indstart)-win1/dat.fs dat.ts(delta(j).indstop)+win1/dat.fs -10 20])
            fprintf ( '     final %g %g \n  - \n' ,j, dat.ts(delta(j).indstart)) 
            pause
        end
        
          
       
        j=j+1;
        detect=1;
    else
        if opt.verbose 
            fprintf([  '     amplitude criteria not fulfilled! \n  -  \n'] ); 
          

            pause
        end
   end
    


    if ~opt.verbose
        waitbar(i/max_n,mh,['Checked ' num2str(i) ' of ' num2str(max_n) ' threshold crossings!  Press Ctrl-C to interrupt.'])
        %progressbar(i/(max_n+20))
    end
end

if ~opt.verbose
waitbar(1,mh,['Detected ' num2str(j) ' delta waves out of ' num2str(max_n) ' threshold crossings!  Thank you and good night!'])
%progressbar(1)
pause(1)
close (mh)
end     


% 
% % final bits of analysis---------------------------------------------------
% 
% % distribution of values:
% allres.ampbin=[0:25:1000];
% allres.freqbin=[0:0.1:5];
% allres.lenbin=[0:0.05:1.5];
% 
% allres.len=histc([delta.len],allres.lenbin);
% allres.mlen=mean([delta.len]);
% allres.stdlen=std([delta.len]);
% 
% allres.freq=histc([delta.freq],allres.freqbin);
% allres.mfreq=mean([delta.freq]);
% allres.stdfreq=std([delta.freq]);
% 
% 
% allres.amp=histc([delta.amp],allres.ampbin);
% allres.mamp=mean([delta.amp]);
% allres.stdamp=std([delta.amp]);
% 
% 
% % ripple props over time (10 sec bins)
% % disp('Hist')
% 
% allres.tsbin=[dat.ts(1):20:dat.ts(end)];
% [allres.c_time,allres.ind_time]=histc([delta.tsstart],allres.tsbin);
% 
% for i=1:length(allres.tsbin)
%     if allres.c_time(i)>0
%         allres.amp_time(i)=mean([delta([allres.ind_time]==i).amp]);
%         allres.len_time(i)=mean([delta([allres.ind_time]==i).len]);
%         allres.freq_time(i)=mean([delta([allres.ind_time]==i).freq]);
%     else
%         allres.amp_time(i)=0;
%         allres.len_time(i)=0;
%         allres.freq_time(i)=0;
%     end
% end
% win=5;
%  [allres.avc] = moving_average(allres.c_time,win,2);
%  [allres.avamp] = moving_average(allres.amp_time,win,2);
%  [allres.avlen] = moving_average(allres.len_time,win,2);
%  [allres.avfreq] = moving_average(allres.freq_time,win,2);
%  
% % wave triggered average of positive-negative wave events;
% %disp('STA')
% 
% 
% allamps=[delta([delta.type]==-1).amp  delta([delta.type]==2).amp];
% if isfield(delta,'ind_peak2')
%     indallamps=[delta([delta.type]==-1).indpeak delta([delta.type]==2).ind_peak2 ];
% else
%      indallamps=[delta([delta.type]==-1).indpeak ];
% end
% [~,ind]=sort(allamps,'descend');
% if length(allamps)>50; use=50;  else use=length(allamps); end;
% [allres.sta_s,allres.sta_t,allres.sta_E] = sta(dat.ts(indallamps(ind(1:use))) ,cscx.f, dat.ts,'n',[],[],[-1 1],1);
% 
% 
% 
% %plot the results
% 
% 
% if opt.plt
%     fh=figure(2);
%     clf
%     set(fh,'name', ' Delta wave extraction results','color','w','PaperPositionMode','auto', 'position',[100 100 600 800] )
%     subplot(5,2, 1:2)
%     plot([0 1],[0 1],'w.');
%     set(gca, 'box', 'off', 'xcolor', 'w' , 'ycolor' ,'w','xlim',[0 1])%,...
%       %'xtick',[],'ytick',[],'outerposition',proppos);
%     xpos=0.01; xpos2=0.5; xpos3=0.8;
%     %xpos2=0.5;
%     fontnm='FixedWidth';
%     text(xpos,1.3, 'Delta waves' , 'fontsize',14,'FontName',fontnm)
%     
%     text(xpos,1, [ pat fn ext ], 'fontsize',12,'FontName',fontnm)
%     text(xpos,0.8, ['Detected: ' num2str(size(delta,2)), ' Delta waves in ' num2str(length(dat.ts)/dat.fs/60) ' mins' ...
%                     ' = ' num2str(size(delta,2)/length(dat.ts)/dat.fs) ' Hz ' ], 'fontsize',10,'FontName',fontnm)
%     
%     text(xpos,0.6, ['mean length: ' num2str(allres.mlen*1000), ' ms' ], 'fontsize',10,'FontName',fontnm)
%     text(xpos2,0.6, ['mean amp: ' num2str(allres.mamp), ' uV' ], 'fontsize',10,'FontName',fontnm)
%     text(xpos,0.4, ['mean freq: ' num2str(allres.mfreq), ' Hz' ], 'fontsize',10,'FontName',fontnm)
%     %text(xpos,0.8, ['      ' fstr.day ' at ' fstr.time ], 'fontsize',14,'FontName',fntstr)
% 
%     h=subplot(5,2,3:4);
%     plot((dat.ts-dat.ts(1))/60,dat.csc,'k');
%    
%     hold on
%     plot((dat.ts([delta.indstart])-dat.ts(1))/60,dat.csc([delta.indstart]),'*r');
%     hold off
%     axis tight
%     ylabel('uV')
%     box off
%     set(h,'xticklabel',[],'TickDir','out', 'xcolor','w')
%     
%     
%     
%     
%     h=subplot(5,2,5:6);
%     plot((allres.tsbin-dat.ts(1))/60,zscore(allres.avc),'k'); hold on
%     plot((allres.tsbin-dat.ts(1))/60,zscore(allres.avamp),'b');
%     plot((allres.tsbin-dat.ts(1))/60,zscore(allres.avlen),'r');
%     plot((allres.tsbin-dat.ts(1))/60,zscore(allres.avfreq),'g');
%     hold off
%     axis tight
%     box off
%     legend({'# events', 'Amplitude','Lengths','Frequency'},'FontSize',7,...
%             'position',[  0.759  0.761        0.171     0.079])  
%     xlabel('Time (min)')
%     ylabel('z-score')
%     set(h,'TickDir','out');
%     set(h, 'position',[0.13    0.49  0.775  0.124]);
%     
%     
%     subplot(5,2,7)
%     plot(allres.sta_t,allres.sta_s,'r')
%     title('Wave triggered average')
%     axis([-1 1 -500 500]);
%     box off
%     
%      
%      subplot(5,2,8)
%      line([ allres.mfreq allres.mfreq],[ 0 max(allres.freq)+5],'color',[1 0 0] ,'linewidth',2)
%      hold on 
%      bar(allres.freqbin,allres.freq,'k', 'barwidth',1)
%      hold off
%      axis([ min(allres.freqbin) max(allres.freqbin) 0 max(allres.freq)+5])
%      title ('Frequency distribution')
%      xlabel('Hz')
% 
%     
%      subplot(5,2,9)
%      line([ allres.mamp allres.mamp],[ 0 max(allres.amp)+5],'color',[1 0 0] ,'linewidth',2)
%      hold on 
%      bar(allres.ampbin,allres.amp,'k', 'barwidth',1)
%      hold off
%      axis([min(allres.ampbin) max(allres.ampbin) 0 max(allres.amp)+5])
%      title ('Amplitude distribution')
%      xlabel('uV')
% 
% 
%      subplot(5,2,10)
%      line([ allres.mlen allres.mlen],[ 0 max(allres.len)+5],'color',[1 0 0] ,'linewidth',2)
%      hold on 
%      bar(allres.lenbin,allres.len,'k','barwidth',1)
%      hold off
%      axis([ min(allres.lenbin) max(allres.lenbin) 0 max(allres.len)+5])
%      title ('Length distribution')
%      
%      print ('-dpdf','-painters' ,[pat  fn '_delta.pdf' ])
%      
%      %ps2pdf('psfile', [pat fn '_delta.ps'], 'pdffile', [pat fn '_delta.pdf'])
%      disp(['  > created '  pat fn '_delta.pdf'])
%      
% 
% end
% save ([pat fn '_delta_res.mat'], 'delta', 'allres');
% warning on all