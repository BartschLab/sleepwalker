function [spindle]=sw_detect_spindle(dat,opt)
%% ------------------------------------------------------------------------
%  [spin,dat,dat,dat.ts]=sw_detect_spindle(dat,opt)
%
% Function to detect spindel events in a lfp trace.
%
% The input signal is an envelope of power (raw signal is zscored -mean removed,
% divided by sd-, rectified, spline fitted envelope generated)
% and canditate events are detected by using a hard threshold
% (the detection limit).
%
% Candidate events are then tested if they comply with criteria set in the
% options structure and then added to a final set of events.
% The results are saved as a matlab file [fn0 '_ripple_res.mat'] in the
% source directory of the data file for further analysis.
%
% There are two modes available:
%  - opt.verbose=1; verbose mode allows the step by step
%                   inspection of every single detection
%                   with detailed command line output on detected events
%                   [to be added: and manual acceptance for each event]
%
%  - opt.verbose=0; automatic mode, runs the whole detection without user
%                   interaction, only presents a summary figure at the end
%                   (if selected)
%
% inputs:
%   - dat: either string argument with filename incl path
%          eg : dat='E:\data\xyz.ncs'
%          structure with fields
%             dat.env  :   envelope of bandpassed signal of interest
%             dat.dat  :   continuoulsy sampled channel data (raw signal)
%             dat.ts   :   time stamps for each dat sample
%             dat.fs   :   sampling frequency
%             (optional)
%             dat.info :   meta info on data
%
%
%   - opt: structure array with options:
%            see sw_run_spindle.m for default values

% Ullrich Bartsch, University of Bristol, 2010
% v 0.3 : Edited by Julia/Ulli for manual spindle detection. In verbose mode, it
% presents putative spindles that pass certain criteria, including length
% and frequency. User is then asked to make a decision whether it is a real
% spindle or something else. 
% v 0.3 : Edited by Julia, verbosePlus mode added 1/6/2016
% v 0.2 : sw version, separate function, cleared up code, event needs to be
%         above detection threshold >50% of its length
% v 0.1 : incl maximum length, options check;added to server: 07/06/13

%--------------------------------------------------------------------------

%% --------------------------------------------------------------------------
% spindle detection
% detect threshold crossings:
global all_detect;
ylims=[-5 40];
yraw=35;
yfilt=20;

start_ind=find(dat.env(1:end-1)<opt.detectlim & dat.env(2:end)>opt.detectlim);
stop_ind=find(dat.env(1:end-1)>opt.detectlim & dat.env(2:end)<opt.detectlim);

if stop_ind(1)< start_ind(1); stop_ind(1)=[]; end; %make sure start and stop match

%opt.verbose=1;
if opt.verbose
    
    figure(1)
    clf
    set(gcf,'color','w','position',[ 15       252         560         706])
    plot(dat.ts,dat.rz,'k')
    set(gca,'xgrid','on')
    hold on
    
    plot(dat.ts,dat.z+yraw,'color',[.5 .5 .5], 'LineWidth',0.1);
    plot(dat.ts,dat.fz+yfilt,'color',[.5 .5 .5]);
    
    %plot(dat.ts,ones(size(dat.ts))*(20+opt.detectlim),'r')
    %plot(dat.ts,ones(size(dat.ts))*(20-opt.detectlim),'r')
    
    plot(dat.ts,dat.env,'-','color','k');
    plot(dat.ts,ones(size(dat.ts))*(opt.detectlim),'r')
    plot(dat.ts,ones(size(dat.ts))*(opt.startendlim),'r--','linewidth',2)
    plot(dat.ts(start_ind),dat.env(start_ind),'go');
    plot(dat.ts(stop_ind),dat.env(stop_ind),'ro');
    
    
    hold off
    xlabel('time (sec)');
    set(gca, 'ylim' ,ylims,'ytick',[0 opt.detectlim])
    %     formatfig
    
    disp('##########################################################################')
    disp('                   Spindle detection: Verbose mode!'  )
    disp('##########################################################################')
    disp(' ')
    disp('                    Hit any key to step through!')
    disp(' ')
end
%start=dat.ts(startind);
%stop=dat.ts(stopind);


if opt.startind~=1
    i=opt.startind;
else
    i=1;
end

max_n=length(start_ind);

%non update message:
if ~opt.verbose
    mh=waitbar(0,['Found ' num2str(max_n) ' threshold crossings! Computing spindle properties now!']);
    pause(0.25)
    waitbar(0,mh,'Press Ctrl-C to interrupt. Set opt.verbose=1 to see individual detctions.' );
end

%tmp=zeros(size(length(start_ind),2));

% for every detection check for surrounding events
j=1;ispin=1;
%spindle=[];

manualDetectIdx=1;
all_detect.dat=dat;
all_detect.opt=opt;

disp ([' sw > startindex set to ' num2str(opt.startind) '!'])
while i<length(start_ind)-1
          
    
    if opt.verbose
        fprintf (['threshold crossing  %g:  tstart %g, tstop %g , length %g \n'] ,i,  dat.ts(start_ind(i)), dat.ts(stop_ind(i)), (dat.ts(stop_ind(i))-dat.ts(start_ind(i))) );
        %disp( ['  length:' num2str(spin_len)  '  gap: ' num2str(spin_gap)  '  amp: '  num2str(spin_mx) ]);
        hold on
        plot(dat.ts(start_ind(i):stop_ind(i)),dat.rz(start_ind(i):stop_ind(i)),'y','linewidth',2);
        hold off
        set(gca,'xlim',[dat.ts(start_ind(i))-opt.pltwin dat.ts(stop_ind(i))+opt.pltwin])
        %         pause(.1) %
        %         formatfig%
    end
    
    ii=0;     %index for jumping events
    detect=0; %set to 1 if we like what we found
    
    % take current preliminary event
    tmp(1)=start_ind(i);
    tmp(2)=stop_ind(i);
    
    % check for length and gap to other events around the current threshold crossing
    dtspin=dat.ts(stop_ind(i))-dat.ts(start_ind(i)); %lentgh
    tgap=dat.ts(start_ind(i+ii+1)) - dat.ts(stop_ind(i+ii)); %gap to next event
    
    
    if ( dtspin>=opt.minlen ) % event is longer than min length
        tmp(1)=start_ind(i);
        tmp(2)=stop_ind(i);
        if opt.verbose; fprintf( '  %2.2f  > min length  \n' , dtspin); end
        
        while ( (dat.ts(start_ind(i+ii+1))-dat.ts(stop_ind(i+ii)) <= opt.mingap)  && (i+ii+1<length(start_ind)) &&  (i+ii+1 <= max_n) ) % other events close?
            tmp(2)=stop_ind(i+ii+1); % set end index too last downward threshold crossing
            if opt.verbose
                
                %disp([ '         '  num2str([ i+ii+1 start_ind(i+ii+1) stop_ind(i+ii+1)...
                %                                     dat.ts(stop_ind(i+ii+1))-dat.ts(start_ind(i+ii+1)) ...
                %                                     dat.ts(stop_ind(i+ii+1))-dat.ts(start_ind(i+ii+1))  ]) ] )
                fprintf( [ ' %2.2f < min gap \n' ] , dat.ts(start_ind(i+ii+1))-dat.ts(stop_ind(i+ii))  )
                
                set(gca,'xlim',[dat.ts(start_ind(i))-opt.pltwin dat.ts(tmp(2))+opt.pltwin])
                
            end
            
            ii=ii+1;
        end
        
        i=i+ii+1;
        j=j+1;
        detect=1;% keep for later
        
        
    elseif (dtspin < opt.minlen) && (tgap <= opt.mingap) && (i+ii+1 <= max_n) % event is too short but next event is close by
        if opt.verbose ;  fprintf( [ 'tspin<minlen  but %2.2f <  min gap \n' ], tgap); end
        tmp(1)=start_ind(i);
        tmp(2)=stop_ind(i);
        
        while  (dat.ts(start_ind(i+ii+1)) - dat.ts(stop_ind(i+ii)) < opt.mingap) && (i+ii+1 < max_n-2)  % more than one event close by?
            if opt.verbose
                fprintf( [ ' %2.2f < min gap \n' ],dat.ts(start_ind(i+ii+1))-dat.ts(stop_ind(i+ii)) );
                %disp( [ num2str(dat.ts(start_ind(i+ii+1))-dat.ts(stop_ind(i+ii))) '   <  mingap! ' ] )
                %disp([ '         '  num2str([ i+ii+1 ...
                %                              dat.ts(stop_ind(i+ii+1))-dat.ts(start_ind(i+ii+1))...
                %                              dat.ts(start_ind(i+ii+1))-dat.ts(stop_ind(i+ii))]) ] );
            end
            tmp(2)=stop_ind(i+ii+1);
            ii=ii+1;
        end
        
        if (dat.ts(tmp(2)) - dat.ts(tmp(1)))  >= opt.minlen  % is it altogether long enough?
            %disp(['final ' num2str([ j tmp(j,:)]) ] )
            j=j+1;
            i=i+ii+1;
            detect=1;
            
        else
            detect=0;
            %tmp=[];
            i=i+ii+1;
        end
        
    else
        disp([num2str(i) 'no detection'])
        i=i+1;
        detect=0;
    end
    
    
    
    
    %calc some properties
    spin_len=dat.ts(tmp(2)) - dat.ts(tmp(1));
    %spin_gap=dat.ts(start_ind(i+1))-dat.ts(stop_ind(i));
    spin_mx= max( dat.fz(tmp(1) : tmp(2)) )*dat.fzstd;
    spin_mn= min( dat.fz(tmp(1) : tmp(2)) )*dat.fzstd;
    spin_amp=sqrt( (spin_mx - spin_mn) )^2 ;
    
    %spin_freq=1/mean(diff(dat.ts(indallmax)));
    if detect
        nabove= length(find(dat.env(tmp(1):tmp(2))> opt.detectlim-opt.startendlim) );
        totlen=  length( dat.env(tmp(1):tmp(2)) );
        if opt.verbose
            fprintf( 'prelim  detection   len = %2.2f,  max = %2.2f,  min = %2.2f, amp = %2.2f \n', spin_len,spin_mx,spin_mn,spin_amp)
        end
    end
    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %    using noise rejection
    %ispin=j-1;
    
     % check if other criteria apply
    if detect ...
            && (spin_amp < opt.maxamp) ...
            && (spin_len > opt.minlen) ...
            && (spin_len < opt.maxlen) ... % && (spin_freq > 6)...
            && (spin_amp > opt.minamp)... %added by Julia 27.1.16
            &&  (nabove/totlen) >= 0.5...
%             &&  ~any(ismember(tmp(1):tmp(2),[opt.noise.ind]))  %Uncomment if
        
    
    
    %% make into function!!
    %apply local threshold for start & stop times changed from nsamples to time window
    % we look for a local threshold with the mingap timewindow
    nlook=dat.fs*opt.localwin;
    
    %start time
    if tmp(1)>nlook
        % start stop crossing or local min
        k1=find( dat.env(tmp(1)-nlook : tmp(1)-1)<opt.startendlim &  dat.env(tmp(1)-(nlook-1):tmp(1))>opt.startendlim, 1,'last' );
    else
        k1=[];
    end
    
    if ~isempty(k1)
        tmp2(1)=tmp(1)-(nlook-max(k1));
    else
        tmp2(1)=tmp(1);
    end
    
    
    % stop time
    if tmp(2)<length(dat.env)-nlook;
        k2=find( dat.env(tmp(2):tmp(2)+nlook-1)>opt.startendlim &  dat.env(tmp(2)+1:tmp(2)+nlook)<opt.startendlim ,1,'first');
    else
        k2=[];
    end
    
    
    if ~isempty(k2)
        tmp2(2)=min(k2)-1+tmp(2);
    else
        tmp2(2)=tmp(2);
    end
    
    % closest local minimum?
    %     [m,k1]=findpeaks( -dat.env(tmp(jj,1)-100:tmp(jj,1)));
    %     [m,k2]=findpeaks( -dat.env(tmp(jj,2):tmp(jj,2)+100));
    %
    %     tmp2(jj,1)=tmp(jj,1)-(100-max(k1));
    %     tmp2(jj,2)=min(k2)-1+tmp(jj,2);
    %disp([k1 k2]);
    
    % check if new start/stop times do not include other detections
    
    
    if detect && exist('spindle','var') && any( dat.ts(tmp(1)) < [spindle.tsstop])
        disp('spindle overlap')
    end
    
   
    
    %% get finale event properties!!
    % all local maxima & minima
    [mx0,mxk0]=findpeaks(  dat.f(tmp2(1):tmp2(2)) );
    [mn0,mnk0]=findpeaks( -dat.f(tmp2(1):tmp2(2)) );
    
    indallmax=tmp2(1)+mxk0-1;
    indallmin=tmp2(1)+mnk0-1;
    
    [~,mmxk]=max(mx0);
    [~,mmnk]=max(mn0);
    
    % absoulute local maximum & minimum
    indabsmax=tmp2(1)+mxk0(mmxk)-1;
    indabsmin=tmp2(1)+mnk0(mmnk)-1;
    
    
    
        spindle(ispin).tsstart=dat.ts(tmp2(1));
        spindle(ispin).tsstop=dat.ts(tmp2(2));
        
        spindle(ispin).tsabsmax=dat.ts(indabsmax);
        spindle(ispin).tsabsmin=dat.ts(indabsmin);
        
        %       add behav score to spindle props?
        %         if ~isempty(eventid)
        %             spindle(jj).state=eventid(indabsmax);
        %         end
        
        spindle(ispin).indabsmax=indabsmax;
        spindle(ispin).indabsmin=indabsmin;
        
        spindle(ispin).tsallmax=dat.ts(indallmax);
        spindle(ispin).tsallmin=dat.ts(indallmin);
        
        spindle(ispin).amplitude=abs (dat.f(indabsmax))+ abs( dat.f(indabsmin));
        spindle(ispin).length=dat.ts(tmp(2))-dat.ts(tmp(1));
        %spindle(jj).freq=length(indallmax)/spindle(jj).length;
        
        spindle(ispin).freq=1/mean(diff(dat.ts(indallmax)));
        
        disp(' ')
        fprintf ('  > %g spindle:   ts %g, amp=%g, f=%g, len=%g \n',...
            ispin, dat.ts(tmp2(1)), spindle(ispin).amplitude, spindle(ispin).freq, spindle(ispin).length );
        
        %spindle(jj).instamp=abs (dat.hil(spindle(jj).indstart : spindle(jj).indstop));
        %spindle(jj).instfreq=(dat.instf(spindle(jj).indstart : spindle(jj).indstop));
        
        
        if opt.verbose==1 && (spin_len > opt.minlen) %will not show you very short ones
            figure(1)
            hold on
            axis ([dat.ts(tmp2(1))-opt.pltwin,dat.ts(tmp2(2))+opt.pltwin, ylims])

            plot(dat.ts(tmp2(1):tmp2(2)), dat.rz(tmp2(1):tmp2(2)) ,'b');
            plot(dat.ts(tmp2(1)),dat.env(tmp2(1)),'g+');
            plot(dat.ts(tmp2(2)),dat.env(tmp2(2)),'r+');

            plot(dat.ts(indallmax),dat.fz(indallmax)+yfilt,'yO');
            plot(dat.ts(indallmin),dat.fz(indallmin)+yfilt,'mO');

            plot(dat.ts(indabsmax),dat.fz(indabsmax)+yfilt,'r+');
            plot(dat.ts(indabsmin),dat.fz(indabsmin)+yfilt,'b+');

            plot( dat.ts( tmp2(1):tmp2(2) ) ,dat.z  ( tmp2(1):tmp2(2) )+yraw,'b');
            plot( dat.ts( tmp2(1):tmp2(2) ), dat.fz( tmp2(1):tmp2(2) )+yfilt,'b');

            hold off;
%             disp(' ')
%             fprintf ('  > %g spindle:   ts %g, amp=%g, f=%g, len=%g \n',...
%                 ispin, dat.ts(tmp2(1)), spindle(ispin).amplitude, spindle(ispin).freq, spindle(ispin).length );

            %disp(['final ' num2str([ jj tmp2]) ] )

%             formatfig
            %             if ~isempty(eventid)
            %                 th=text(spindle(jj).tsstart-(opt.pltwin)+0.1,40,stages{eventid(tmp2(1))},'fontsize',20);
            %             end
                %verbosePlus Mode Feedback
    %Dummy character to make the code throgh the loop
    if opt.verbosePlus; %verbosePlus = 1
        str='0';
        while(str ~= 'z' && str ~= 's' && str ~= 'n' && str ~= 'm')
            prompt = '   > What is this? Seizure = z. Spindle = s. Neither = n. Unsure = m. ';
            str = input(prompt,'s');
            %If user presses enter without entering a character,
            %str will be empty, causing the while loop to fail. So if
            %str is empty, put a dummy character to make the code
            %through the loop again
            if(isempty(str) ||length(str)>=2)
                str='0';
            end

            if  str == 'z';
                all_detect.sz_events(manualDetectIdx) = dat.ts(tmp(1));
                all_detect.sp_events(manualDetectIdx) = 0;
                all_detect.non_events (manualDetectIdx)= 0;
                all_detect.unsure_events(manualDetectIdx) = 0;
            elseif str == 's'
                all_detect.sz_events(manualDetectIdx) = 0;
                all_detect.sp_events(manualDetectIdx) = dat.ts(tmp(1));
                all_detect.non_events (manualDetectIdx)= 0;
                all_detect.unsure_events(manualDetectIdx) = 0;
            elseif str == 'n'
                all_detect.sz_events(manualDetectIdx) = 0;
                all_detect.sp_events(manualDetectIdx) = 0;
                all_detect.non_events (manualDetectIdx)= dat.ts(tmp(1));
                all_detect.unsure_events(manualDetectIdx) = 0;
            elseif str == 'm'
                all_detect.sz_events(manualDetectIdx) = 0;
                all_detect.sp_events(manualDetectIdx) = 0;
                all_detect.non_events (manualDetectIdx)= 0;
                all_detect.unsure_events(manualDetectIdx) = dat.ts(tmp(1));
            else
                fprintf('   > Invalid answer! Try again...\n');
            end
        end
        all_detect.start=all_detect.start+1;
        all_detect.spindle(manualDetectIdx).tsstart=dat.ts(tmp2(1));
        all_detect.spindle(manualDetectIdx).tsstop=dat.ts(tmp2(2));
        all_detect.spindle(manualDetectIdx).tsabsmax=dat.ts(indabsmax);
        all_detect.spindle(manualDetectIdx).tsabsmin=dat.ts(indabsmin);
        all_detect.spindle(manualDetectIdx).indabsmax=indabsmax;
        all_detect.spindle(manualDetectIdx).indabsmin=indabsmin;
        all_detect.spindle(manualDetectIdx).tsallmax=dat.ts(indallmax);
        all_detect.spindle(manualDetectIdx).tsallmin=dat.ts(indallmin);
        all_detect.spindle(manualDetectIdx).amplitude=abs (dat.f(indabsmax))+ abs( dat.f(indabsmin));
        all_detect.spindle(manualDetectIdx).length=dat.ts(tmp(2))-dat.ts(tmp(1));
        all_detect.spindle(manualDetectIdx).freq=1/mean(diff(dat.ts(indallmax)));
        all_detect.manualDetectNum=manualDetectIdx;
        save('all_detections.mat','all_detect');
        manualDetectIdx=manualDetectIdx+1;
    end
    pause


            %

            %            delete(th)
        end
        ispin=ispin+1;
    else
        if opt.verbose
            hold on
            figure(1)
            set(gca,'xlim',[dat.ts(tmp(1))-opt.pltwin  dat.ts(tmp(2))+opt.pltwin])
            %plot( dat.ts( tmp(1):tmp(2)) ,dat.z  ( tmp(1):tmp(2) ) +30,'r');
            %plot( dat.ts( tmp(1):tmp(2)) , dat.fz( tmp(1):tmp(2) ) +20,'r');
            plot(dat.ts(tmp(1):tmp(2)), dat.rz(tmp(1):tmp(2)) ,'r');
            hold off
            disp(['  >  criteria not met! '])
            
            %             formatfig%
            pause
            
            
        end
    end
  
end





if ~opt.verbose
    mh=waitbar(i/max_n,mh,['Checked ' num2str(i) ' of ' num2str(max_n) ' threshold crossings!  Press Ctrl-C to interrupt.']);
    %progressbar(i/(max_n+20))
end


if ~opt.verbose
    
        waitbar(i/max_n,mh,['Detected ' num2str(ispin) ' spindles out of ' num2str(max_n) ' threshold crossings! ']);
        pause(.5)
        close(mh)
    progressbar(1)
end
end








