%FLEXD_ISAC_ALLFIGURES  Reproduce all numerical results (Fig. 2, 3, 4, 5) of
%   T. Perera, S. Atapattu, C. Weeraddana, J. Evans, "Opportunistic
%   Beamforming and Dynamic Scheduling for Multi-User MIMO-ISAC Systems,"
%   IEEE VTC2025-Spring.
%
%   Fig. 2: sum rate vs maximum BS power,   P_max^(k)  = 30 dBm, K = 3,4,5
%   Fig. 3: sum rate vs maximum user power, P_max^(BS) = 40 dBm, K = 3,4,5
%   Fig. 4: sum rate vs radar SCNR threshold (4...20 dB),        K = 3,4,5
%   Fig. 5: sum rate vs number of users (2...8), P_max^(BS) = 35 and 40 dBm
%   Curves in every figure: FlexD (Algorithm 1), HD baseline, ZF baseline.
%   (Fig. 1 of the paper is the system illustration, not a result.)
%
%   Single self-contained file, base MATLAB only. Run it as a script.
%   Results are saved to results_all_figures.mat after every point and the
%   run resumes from that file; delete the file to recompute everything.
%
%   HOW TO READ THE COMMENTS
%     [paper]    value / equation / algorithm step taken from the paper
%     [assumed]  NOT given in the paper, so a value had to be chosen
%     [note]     place where the printed text cannot be used literally
%
%   What the paper does not state (so it is [assumed] here): SCNR threshold
%   of Figs. 2, 3, 5, carrier frequency, noise power, target and clutter
%   distances, number of data streams, statistics of the reflection
%   coefficients, the factor Delta, the stopping rule of Algorithm 1, the
%   powers used in Fig. 4, and the exact HD and ZF baselines.

clear; clc;                                 % start from a clean workspace and command window

%% ======================= PARAMETERS ==================================
p.Nt        = 6;                            % [paper] Sec. IV: number of BS transmit antennas N_t
p.Nr        = 4;                            % [paper] Sec. IV: number of BS receive antennas N_r
p.Lk        = 4;                            % [paper] Sec. IV: number of antennas per user L_k
p.area      = 1000;                         % [paper] Sec. IV: side of the 1 x 1 km^2 area, in metres
p.theta0    = 45;                           % [paper] Sec. IV: radar target angle theta_0 (degrees)
p.thetaC    = [0 90];                       % [paper] Sec. IV: clutter angles theta_m (degrees)
p.G_dB      = 10;                           % [paper] Sec. IV: antenna gain of the free-space path loss (dB)
p.dOverLam  = 0.5;                          % [paper] Sec. IV: half-wavelength spacing, d_t/lambda = d_r/lambda
p.gammaMin_dB = 10;                         % [assumed] SCNR threshold gamma_min of (9b) for Figs. 2, 3, 5 (dB)
p.fc        = 28e9;                         % [assumed] carrier frequency (Hz), sets the wavelength lambda
p.noise_dBm = -89;                          % [assumed] noise power sigma_B^2 = sigma_k^2 of (1), (3) (dBm)
p.d0        = 276;                          % [assumed] BS-to-target distance (m), sets |beta_0|
p.dC        = [276 276];                    % [assumed] BS-to-clutter distances (m), set |beta_m|
p.dMin      = 10;                           % [assumed] smallest allowed distance between two nodes (m)
p.Delta     = 1e4;                          % [assumed] user-defined factor Delta of Algorithm 2, line 2
p.betaFading = true;                        % [assumed] beta_0, beta_m drawn complex Gaussian around the free-space value
p.T         = 2;                            % [assumed] data streams per user, T_{B,k} = T_{k,B}
p.uuInterf  = false;                        % [paper] false = DL rate (4) and receiver (17) exactly as printed (no UL-user term)
p.maxIter   = 80;                           % [assumed] largest number of passes of the repeat loop of Algorithm 1
p.maxIterSearch = 40;                       % [assumed] passes used while the pattern search compares candidate sets D
p.epsRate   = 1e-3;                         % [assumed] epsilon of Algorithm 1, line 11 (nat/s/Hz)
p.epsInit   = 1e-6;                         % [assumed] epsilon of Algorithm 2, line 13 (relative)
p.scnrTol   = 0.01;                         % [assumed] accuracy of the multiplier mu: SCNR within 1 % above gamma_min

%% ======================= SIMULATION SET-UP ===========================
nMC     = 200;                              % [assumed] number of random channel realisations averaged per point
Kset    = [3 4 5];                          % [paper] network sizes in Figs. 2, 3, 4 (legend: 3, 4, 5 users)
PbsAxis = 25:5:50;                          % [paper] Fig. 2 x-axis: maximum BS power (dBm)
PueFix  = 30;                               % [paper] Fig. 2 and Fig. 5 captions: P_max^(k) = 30 dBm
PueAxis = 20:5:40;                          % [paper] Fig. 3 x-axis: maximum user power (dBm)
PbsFix  = 40;                               % [paper] Fig. 3 caption: P_max^(BS) = 40 dBm
gamAxis = 4:2:20;                           % [paper] Fig. 4 x-axis: radar SCNR threshold (dB)
Pbs4    = 40;                               % [assumed] BS power used for Fig. 4 (not in its caption)
Pue4    = 30;                               % [assumed] user power used for Fig. 4 (not in its caption)
Kaxis   = 2:8;                              % [paper] Fig. 5 x-axis: number of users
Pbs5    = [35 40];                          % [paper] Fig. 5 legend: P_max^(BS) = 35 dBm and 40 dBm

resFile = 'results_all_figures.mat';        % file in which finished points are stored
R2 = nan(numel(Kset), numel(PbsAxis), 3);   % Fig. 2 results: (K, BS power, [FlexD HD ZF])
R3 = nan(numel(Kset), numel(PueAxis), 3);   % Fig. 3 results: (K, user power, [FlexD HD ZF])
R4 = nan(numel(Kset), numel(gamAxis), 3);   % Fig. 4 results: (K, SCNR threshold, [FlexD HD ZF])
R5 = nan(numel(Pbs5), numel(Kaxis), 3);     % Fig. 5 results: (BS power, K, [FlexD HD ZF])
if isfile(resFile)                          % if an earlier run left results behind ...
    load(resFile, 'R2', 'R3', 'R4', 'R5');  % ... load them so finished points are not recomputed
end                                         % end of resume check

%% ======================= SIMULATION ==================================
t0 = tic;                                   % start a timer for the progress messages
for ik = 1:numel(Kset)                      % loop over the network sizes of Fig. 2
    for ip = 1:numel(PbsAxis)               % loop over the BS powers of Fig. 2
        if ~isnan(R2(ik,ip,1)), continue; end                               % skip a point that is already stored
        R2(ik,ip,:) = run_point(Kset(ik), PbsAxis(ip), PueFix, p, nMC);     % average sum rates of this Fig. 2 point
        save(resFile, 'R2', 'R3', 'R4', 'R5');                              % store the progress on disk
        fprintf('Fig.2  K=%d  Pbs=%2d dBm : FlexD %5.1f  HD %5.1f  ZF %5.1f   [%5.0f s]\n', Kset(ik), PbsAxis(ip), R2(ik,ip,:), toc(t0));   % progress line
    end                                     % end of loop over BS power
end                                         % end of loop over network size
for ik = 1:numel(Kset)                      % loop over the network sizes of Fig. 3
    for ip = 1:numel(PueAxis)               % loop over the user powers of Fig. 3
        if ~isnan(R3(ik,ip,1)), continue; end                               % skip a point that is already stored
        R3(ik,ip,:) = run_point(Kset(ik), PbsFix, PueAxis(ip), p, nMC);     % average sum rates of this Fig. 3 point
        save(resFile, 'R2', 'R3', 'R4', 'R5');                              % store the progress on disk
        fprintf('Fig.3  K=%d  Pue=%2d dBm : FlexD %5.1f  HD %5.1f  ZF %5.1f   [%5.0f s]\n', Kset(ik), PueAxis(ip), R3(ik,ip,:), toc(t0));   % progress line
    end                                     % end of loop over user power
end                                         % end of loop over network size
for ik = 1:numel(Kset)                      % loop over the network sizes of Fig. 4
    for ip = 1:numel(gamAxis)               % loop over the SCNR thresholds of Fig. 4
        if ~isnan(R4(ik,ip,1)), continue; end                               % skip a point that is already stored
        q = p;                              % copy the parameter set ...
        q.gammaMin_dB = gamAxis(ip);        % ... and replace gamma_min of (9b) by the Fig. 4 x-axis value
        R4(ik,ip,:) = run_point(Kset(ik), Pbs4, Pue4, q, nMC);              % average sum rates of this Fig. 4 point
        save(resFile, 'R2', 'R3', 'R4', 'R5');                              % store the progress on disk
        fprintf('Fig.4  K=%d  SCNR=%2d dB  : FlexD %5.1f  HD %5.1f  ZF %5.1f   [%5.0f s]\n', Kset(ik), gamAxis(ip), R4(ik,ip,:), toc(t0));   % progress line
    end                                     % end of loop over SCNR threshold
end                                         % end of loop over network size
for ib = 1:numel(Pbs5)                      % loop over the two BS powers of Fig. 5
    for ik = 1:numel(Kaxis)                 % loop over the number of users of Fig. 5
        if ~isnan(R5(ib,ik,1)), continue; end                               % skip a point that is already stored
        R5(ib,ik,:) = run_point(Kaxis(ik), Pbs5(ib), PueFix, p, nMC);       % average sum rates of this Fig. 5 point
        save(resFile, 'R2', 'R3', 'R4', 'R5');                              % store the progress on disk
        fprintf('Fig.5  Pbs=%d dBm  K=%d   : FlexD %5.1f  HD %5.1f  ZF %5.1f   [%5.0f s]\n', Pbs5(ib), Kaxis(ik), R5(ib,ik,:), toc(t0));     % progress line
    end                                     % end of loop over number of users
end                                         % end of loop over BS power

%% ======================= FIGURES =====================================
lgK = {'3 users', '4 users', '5 users'};                                    % legend entries of Figs. 2-4 (as in the paper)
lgP = {'$P_{max}^{BS}=35\,$dBm', '$P_{max}^{BS}=40\,$dBm'};                 % legend entries of Fig. 5 (as in the paper)
plot_fig(PbsAxis, R2, lgK, '$\mathbf{P_{max}^{BS}}$\textbf{(dBm)}', [25 50], [0 60], 'northwest', 1);   % draw Fig. 2
exportgraphics(gcf, 'fig2_sumrate_vs_Pbs.png', 'Resolution', 300);          % save Fig. 2 as an image
plot_fig(PueAxis, R3, lgK, '$\mathbf{P_{max}^{UE}}$\textbf{(dBm)}', [20 40], [10 50], 'best', 2);       % draw Fig. 3
exportgraphics(gcf, 'fig3_sumrate_vs_Pue.png', 'Resolution', 300);          % save Fig. 3 as an image
plot_fig(gamAxis, R4, lgK, '\textbf{Radar SCNR (dB)}', [4 20], [0 60], 'northeast', 1);                 % draw Fig. 4
exportgraphics(gcf, 'fig4_sumrate_vs_SCNR.png', 'Resolution', 300);         % save Fig. 4 as an image
plot_fig(Kaxis, R5, lgP, '\textbf{Users}', [2 8], [0 100], 'northwest', 1);                             % draw Fig. 5
exportgraphics(gcf, 'fig5_sumrate_vs_users.png', 'Resolution', 300);        % save Fig. 5 as an image


%% ======================= LOCAL FUNCTIONS =============================
function r = run_point(K, Pbs_dBm, Pue_dBm, p, nMC)
% Average [FlexD HD ZF] sum rate of one point of a figure over nMC channels
acc = zeros(1,3);                           % running sum of the three sum rates
for n = 1:nMC                               % loop over the channel realisations
    acc = acc + flexd_isac_trial(K, Pbs_dBm, Pue_dBm, p, n);   % one realisation; seed n is reused at every point so curves are smooth
end                                         % end of loop over realisations
r = acc/nMC;                                % "average communication throughput" plotted in Sec. IV
end                                         % end of run_point

% =======================================================================
function plot_fig(x, R, names, xl, xlims, ylims, loc, ncol)
% Draw one figure in the style of the paper: colour/marker = group, line style = scheme
col = [0.27 0.45 0.69; 0.89 0.29 0.29; 0.40 0.74 0.69];    % blue, red, green as in the paper's figures
mk  = {'o', '^', 'x'};                      % markers of the groups (circle, triangle, cross) as in the paper
ls  = {'-', '--', ':'};                     % line styles: FlexD solid, HD dashed, ZF dotted, as in the paper
nG  = size(R,1);                            % number of groups (network sizes, or BS powers in Fig. 5)
fig = figure('Color', 'w', 'Position', [100 100 520 480]);  % open a new white figure window
if ~isMATLABReleaseOlderThan('R2025a')      % newer MATLAB versions can open figures in a dark theme
    theme(fig, 'light');                    % force the light theme so the figure looks like the paper's
end                                         % end of theme check
hold on; box on; grid on;                   % keep all curves, draw the frame and the grid
for ig = 1:nG                               % loop over the groups
    for is = 1:3                            % loop over the schemes FlexD, HD, ZF
        plot(x, squeeze(R(ig,:,is)), 'LineStyle', ls{is}, 'Marker', mk{ig}, 'Color', col(ig,:), 'LineWidth', 1.3, 'MarkerSize', 7);   % one curve
    end                                     % end of loop over schemes
end                                         % end of loop over groups
h   = gobjects(1, nG+3);                    % handles of the legend entries
txt = cell(1, nG+3);                        % texts of the legend entries
for ig = 1:nG                               % one marker-only legend entry per group
    h(ig)   = plot(nan, nan, mk{ig}, 'Color', col(ig,:), 'LineWidth', 1.3, 'MarkerSize', 7);   % invisible point that carries the marker
    txt{ig} = names{ig};                    % its legend text
end                                         % end of loop over groups
sn = {'FlexD', 'HD', 'ZF'};                 % names of the three schemes
for is = 1:3                                % one line-only legend entry per scheme
    h(nG+is)   = plot(nan, nan, 'k', 'LineStyle', ls{is}, 'LineWidth', 1.3);   % invisible black line that carries the line style
    txt{nG+is} = sn{is};                    % its legend text
end                                         % end of loop over schemes
legend(h, txt, 'Location', loc, 'NumColumns', ncol, 'Interpreter', 'latex');   % draw the legend
xlabel(xl, 'Interpreter', 'latex');         % x-axis label as in the paper
ylabel('\textbf{Sum rate (nat/s/Hz)}', 'Interpreter', 'latex');                % y-axis label as in the paper
set(gca, 'TickLabelInterpreter', 'latex', 'FontSize', 12, 'XTick', x);         % tick marks at the simulated points
xlim(xlims);                                % x-axis range as in the paper
ylim(ylims);                                % y-axis range as in the paper
end                                         % end of plot_fig

% =======================================================================
function rate = flexd_isac_trial(K, Pbs_dBm, Pue_dBm, p, seed)
% One channel realisation. Returns rate = [FlexD, HD, ZF] in nat/s/Hz.
% Everything is normalised by the noise power: sigma^2 = 1, powers in mW.
s = RandStream('mt19937ar', 'Seed', seed);  % random generator of this realisation (reproducible)
c = make_channels(K, p, s);                 % draw user positions, channels and reflection coefficients
c.Pbs  = 10^(Pbs_dBm/10);                   % P_max^(BS) of (9c), converted from dBm to mW
c.Pue  = 10^(Pue_dBm/10);                   % P_max^(k) of (9d), converted from dBm to mW
c.gmin = 10^(p.gammaMin_dB/10);             % gamma_min of (9b), converted from dB to linear

% ---- HD and ZF baselines (Sec. IV: equal UL/DL sets, uniform time split) ----
nD  = ceil(K/2);                            % [paper] "equivalent user distribution between UL and DL sets"
DA  = false(1,K);                           % slot A: start with nobody in the DL set D
DA(1:nD) = true;                            % slot A: users 1..nD are DL users, the rest are UL users
DB  = ~DA;                                  % slot B: UL and DL roles swapped
rA  = wmmse_isac(DA, c, p, p.maxIter);      % HD, slot A: beamformers optimised for this fixed set D
rB  = wmmse_isac(DB, c, p, p.maxIter);      % HD, slot B: beamformers optimised for the swapped set
rHD = 0.5*(rA + rB);                        % [paper] "uniform temporal resource allocation": each slot half of the time
rZF = 0.5*(zf_rate(DA, c, p) + zf_rate(DB, c, p));   % ZF baseline on the same two slots, no optimisation

% ---- FlexD: Algorithm 1, lines 3-15, pattern (direct) search over D ----
cache  = nan(1, 2^K);                       % sum rate of every set D visited so far (avoids repeated work)
rBest  = max(rA, rB);                       % Algorithm 1, lines 12-14: best rate found so far (rate*)
starts = {DA, DB};                          % the search is started from the two static sets
Dfin   = false(0,K);                        % list of the sets D at which the searches stop
for is = 1:2                                % loop over the two starting sets
    D = starts{is};                         % current DL set D
    [rCur, cache] = eval_partition(D, c, p, cache);         % sum rate of the current set
    improved = true;                        % flag: the last sweep found a better set
    while improved                          % Algorithm 1, line 3: D <- PatternSearch(K)
        improved = false;                   % reset the flag for this sweep
        rN = zeros(1,K);                    % sum rates of the K neighbouring sets
        for k = 1:K                         % each neighbour moves one user between UL and DL
            Dn = D;                         % copy the current set
            Dn(k) = ~Dn(k);                 % switch the direction of user k
            [rN(k), cache] = eval_partition(Dn, c, p, cache);   % Algorithm 1, lines 4-11 for this neighbour
        end                                 % end of loop over neighbours
        [rmax, kb] = max(rN);               % best neighbour
        if rmax > rCur + 1e-9               % Algorithm 1, line 12: is it better than the current set?
            rCur = rmax;                    % accept its rate
            D(kb) = ~D(kb);                 % move to the better set (Algorithm 1, line 13)
            improved = true;                % and sweep again from there
        end                                 % end of acceptance test
    end                                     % end of pattern search from this start
    Dfin(end+1,:) = D;                      %#ok<AGROW> remember the set at which the search stopped
end                                         % end of loop over starting sets
Dfin = unique(Dfin, 'rows');                % remove a duplicate if both searches ended at the same set
for i = 1:size(Dfin,1)                      % loop over the selected sets
    D = Dfin(i,:);                          % selected DL set D*
    if isequal(D, DA) || isequal(D, DB), continue; end      % the static sets were already optimised above
    rBest = max(rBest, wmmse_isac(D, c, p, p.maxIter));     % Algorithm 1, lines 12-14: keep the best sum rate
end                                         % end of loop over selected sets
rate = [rBest, rHD, rZF];                   % output: FlexD, HD and ZF sum rates of this realisation
end                                         % end of flexd_isac_trial

% =======================================================================
function c = make_channels(K, p, s)
% Sec. II and Sec. IV: geometry, Rayleigh channels, steering vectors, reflections
lam  = 3e8/p.fc;                            % wavelength lambda (m)
G    = 10^(p.G_dB/10);                      % [paper] 10 dB antenna gain, converted to linear
sig2 = 10^(p.noise_dBm/10);                 % noise power sigma^2 in mW
pg   = @(d) G*(lam./(4*pi*d)).^2/sig2;      % [paper] free-space path gain at distance d, divided by sigma^2
cn   = @(m,n) (randn(s,m,n) + 1j*randn(s,m,n))/sqrt(2);     % m x n matrix of CN(0,1) entries (Rayleigh fading)
pos  = (rand(s,K,2) - 0.5)*p.area;          % [paper] users placed uniformly at random in the 1 x 1 km^2 area, BS at the centre
dB   = max(sqrt(sum(pos.^2,2)), p.dMin);    % BS-to-user distances (m)
c.K = K;                                    % number of users K
c.Nt = p.Nt;                                % N_t
c.Nr = p.Nr;                                % N_r
c.L = p.Lk;                                 % L_k
c.T = min([p.T, p.Lk, p.Nt, p.Nr]);         % number of streams per user (cannot exceed the antenna numbers)
c.HB = cell(1,K);                           % H_{B,k} of (1): channel user k -> BS, size N_r x L_k
c.Hd = cell(1,K);                           % H_{k,B} of (3): channel BS -> user k, size L_k x N_t
c.Hu = cell(K,K);                           % H_{jk} of (12): channel user k -> user j, size L_j x L_k
for k = 1:K                                 % loop over users
    c.HB{k} = sqrt(pg(dB(k)))*cn(p.Nr, p.Lk);               % [paper] flat Rayleigh fading UL channel with free-space path loss
    c.Hd{k} = sqrt(pg(dB(k)))*cn(p.Lk, p.Nt);               % [paper] flat Rayleigh fading DL channel with free-space path loss
end                                         % end of loop over users
for j = 1:K                                 % loop over receiving users
    for k = 1:K                             % loop over transmitting users
        if j ~= k                           % only between different users
            d = max(norm(pos(j,:) - pos(k,:)), p.dMin);     % user-to-user distance (m)
            c.Hu{j,k} = sqrt(pg(d))*cn(p.Lk, p.Lk) * double(p.uuInterf);   % [paper] Rayleigh user-user channel; unused (zero) when (4), (17) are taken as printed
        end                                 % end of j ~= k
    end                                     % end of loop over transmitting users
end                                         % end of loop over receiving users
at = @(th) exp(1j*2*pi*p.dOverLam*(0:p.Nt-1).'*sind(th))/sqrt(p.Nt);   % [paper] transmit steering vector a_t(theta), Sec. II-C
ar = @(th) exp(1j*2*pi*p.dOverLam*(0:p.Nr-1).'*sind(th))/sqrt(p.Nr);   % [paper] receive steering vector a_r(theta), Sec. II-C
c.at0 = at(p.theta0);                       % a_t(theta_0) towards the target
c.ar0 = ar(p.theta0);                       % a_r(theta_0) from the target
nC = numel(p.thetaC);                       % number of clutter sources |M|
c.atC = zeros(p.Nt, nC);                    % a_t(theta_m) of all clutter sources (columns)
c.arC = zeros(p.Nr, nC);                    % a_r(theta_m) of all clutter sources (columns)
for m = 1:nC                                % loop over clutter sources
    c.atC(:,m) = at(p.thetaC(m));           % transmit steering vector of clutter m
    c.arC(:,m) = ar(p.thetaC(m));           % receive steering vector of clutter m
end                                         % end of loop over clutter sources
c.b0 = pg(2*p.d0);                          % [paper] |beta_0|^2/sigma^2 "based on free-space path loss" (round trip 2*d0)
c.bC = pg(2*p.dC);                          % [paper] |beta_m|^2/sigma^2 "based on free-space path loss" (round trip 2*dC)
if p.betaFading                             % [assumed] random complex reflection coefficients
    c.b0 = c.b0*abs(cn(1,1))^2;             % target: beta_0 ~ CN(0, free-space value)
    c.bC = c.bC.*abs(cn(1,numel(p.dC))).^2; % clutter: beta_m ~ CN(0, free-space value)
end                                         % end of reflection-coefficient draw
end                                         % end of make_channels

% =======================================================================
function [r, cache] = eval_partition(D, c, p, cache)
% Sum rate of the DL set D, used by the pattern search (with a look-up table)
idx = sum(D .* 2.^(0:c.K-1)) + 1;           % unique index of the set D (binary code of its members)
if ~isnan(cache(idx))                       % was this set evaluated before?
    r = cache(idx);                         % yes: reuse the stored sum rate
    return;                                 % and leave
end                                         % end of look-up
r = wmmse_isac(D, c, p, p.maxIterSearch);   % no: run Algorithm 1, lines 4-11 for this set
cache(idx) = r;                             % store the result
end                                         % end of eval_partition

% =======================================================================
function best = wmmse_isac(D, c, p, maxIter)
% Algorithm 2 (initialisation) followed by Algorithm 1, lines 4-11, for a fixed DL set D
K  = c.K;                                   % number of users
dl = find(D);                               % indices of the DL users (set D)
ul = find(~D);                              % indices of the UL users (set U = K \ D)
best = 0;                                   % Algorithm 1, line 4: r <- 0 (stays 0 in outage)
if isempty(dl), return; end                 % no DL signal z[t]: SCNR (8) is zero, (9b) infeasible -> outage

% ---------------- Algorithm 2: beamformer initialisation ----------------
VB = cell(1,K);                             % UL transmit beamformers V_{B,k}
Vd = cell(1,K);                             % DL transmit beamformers V_{k,B}
for k = ul                                  % loop over UL users
    V = pinv(c.HB{k});                      % Alg. 2, line 1: pseudo-inverse of the channel matrix (ZF solution)
    V = V(:,1:c.T);                         % keep one column per data stream
    VB{k} = sqrt(c.Pue/p.Delta)*V/norm(V,'fro');            % Alg. 2, line 2: scale to P_max^(k)/Delta
end                                         % end of loop over UL users
S   = zeros(c.Nt);                          % DL transmit covariance sum_j V_{j,B} V_{j,B}^H (zero before the loop)
gam = 0;                                    % Alg. 2, line 3: gamma_r <- 0
for it = 1:50                               % Alg. 2, line 4: repeat
    gamOld = gam;                           % Alg. 2, line 5: gamma_r' <- gamma_r
    R  = cov_R(S, VB, ul, c);               % Alg. 2, line 6: update R using (7)
    Th = (c.at0*c.ar0')*(R\(c.ar0*c.at0')); % Alg. 2, line 7: Theta = A^H(theta_0) R^-1 A(theta_0)
    Th = (Th + Th')/2;                      % remove rounding error so that Theta is exactly Hermitian
    [Q, Lam] = eig(Th, 'vector');           % Alg. 2, line 8: eigendecomposition Theta = Q Lambda Q^H
    [Lam, o] = sort(real(Lam), 'descend');  % order the eigenvalues, largest first
    nq  = c.T;                              % Alg. 2, line 9: number of top eigenvectors kept (= streams per user here)
    Q   = Q(:,o(1:nq));                     % Alg. 2, line 9: Q' = top eigenvectors
    Lam = max(Lam(1:nq), 0);                % Alg. 2, line 9: Lambda' = top eigenvalues
    Lam = sqrt(c.Pbs/K)*Lam/norm(Lam);      % Alg. 2, line 10: Lambda <- sqrt(P_max^(BS)/|K|) Lambda/||Lambda||
    Vr  = Q*diag(Lam);                      % Alg. 2, line 11: V_{k,B} <- Q diag(Lambda)
    S   = numel(dl)*(Vr*Vr');               % DL covariance when every DL user uses this beamformer
    gam = scnr(S, VB, ul, c);               % Alg. 2, line 12: gamma_r using (8)
    if abs(gam - gamOld) <= p.epsInit*max(gam,1), break; end   % Alg. 2, line 13: until |gamma_r - gamma_r'| <= eps
end                                         % end of the repeat loop of Algorithm 2
if gam < c.gmin, return; end                % text below (9): (9b) cannot be satisfied -> system outage, zero rate
for k = dl                                  % loop over DL users
    Vd{k} = Vr;                             % Alg. 2, line 11: initial DL beamformer of user k
end                                         % end of loop over DL users
best = sum_rate(Vd, VB, dl, ul, c);         % sum rate (9a) of the feasible starting point
for k = dl                                  % loop over DL users
    Vz = pinv(c.Hd{k});                     % Alg. 2, line 1: pseudo-inverse of the DL channel (ZF solution)
    Vz = Vz(:,1:c.T);                       % keep one column per data stream
    Vd{k} = sqrt(0.5)*Vr + sqrt(0.5*c.Pbs/K)*Vz/norm(Vz,'fro');   % [note] Theta has rank one, so line 11 alone gives a single non-zero stream that (16) can never re-activate; half of the power is put on the line-1 ZF beams
end                                         % end of loop over DL users

% ---------------- Algorithm 1: repeat loop (lines 5-11) -----------------
I_L = eye(c.L);                             % identity of size L_k (noise term sigma_k^2 I with sigma^2 = 1)
I_r = eye(c.Nr);                            % identity of size N_r (noise term sigma_B^2 I with sigma^2 = 1)
UB = cell(1,K);                             % UL receive beamformers U_{B,k}
WB = cell(1,K);                             % UL weight matrices W_{B,k}
Ud = cell(1,K);                             % DL receive beamformers U_{k,B}
Wd = cell(1,K);                             % DL weight matrices W_{k,B}
mu = 0;                                     % Lagrange multiplier mu of the radar constraint in (13)
rPrev = -inf;                               % Alg. 1, line 6: rate of the previous pass (W')
for it = 1:maxIter                          % Alg. 1, line 5: repeat
    S = zeros(c.Nt);                        % DL transmit covariance of the current point
    for j = dl                              % loop over DL users
        S = S + Vd{j}*Vd{j}';               % sum_j V_{j,B} V_{j,B}^H
    end                                     % end of loop over DL users
    J = I_r;                                % bracket of (14): starts with sigma_B^2 I
    for i = ul                              % loop over UL users
        HV = c.HB{i}*VB{i};                 % H_{B,i} V_{B,i}
        J = J + HV*HV';                     % (14): add H_{B,i} V_{B,i} V_{B,i}^H H_{B,i}^H
    end                                     % end of loop over UL users
    r = 0;                                  % Alg. 1, line 10: rate accumulator
    for k = ul                              % loop over UL users
        HV = c.HB{k}*VB{k};                 % H_{B,k} V_{B,k}
        UB{k} = J\HV;                       % Alg. 1, line 7: receive beamformer U_{B,k}, eq. (14)
        WB{k} = herm(inv(eye(size(HV,2)) - UB{k}'*HV));     % Alg. 1, line 8: weight W_{B,k}, eq. (15)
        r = r + real(logdet(WB{k}));        % Alg. 1, line 10: add log det W_{B,i}
    end                                     % end of loop over UL users
    for k = dl                              % loop over DL users
        Jk = c.Hd{k}*S*c.Hd{k}' + I_L;      % bracket of (17): sum_j H_{k,B} V_{j,B} V_{j,B}^H H_{k,B}^H + sigma_k^2 I
        for i = ul                          % loop over UL users
            HV = c.Hu{k,i}*VB{i};           % UL user i seen at DL user k (zero when (17) is used as printed)
            Jk = Jk + HV*HV';               % add it to the bracket
        end                                 % end of loop over UL users
        HV = c.Hd{k}*Vd{k};                 % H_{k,B} V_{k,B}
        Ud{k} = Jk\HV;                      % Alg. 1, line 7: receive beamformer U_{k,B}, eq. (17)
        Wd{k} = herm(inv(eye(size(HV,2)) - Ud{k}'*HV));     % Alg. 1, line 8: weight W_{k,B}, eq. (18)
        r = r + real(logdet(Wd{k}));        % Alg. 1, line 10: add log det W_{j,B}
    end                                     % end of loop over DL users
    if it > 1                               % from the second pass on, r is the rate of an updated point
        best = max(best, r);                % Alg. 1, lines 12-13: keep the best sum rate
        if abs(r - rPrev) <= p.epsRate, break; end          % Alg. 1, line 11: until |r - r'| <= epsilon
    end                                     % end of convergence test
    rPrev = r;                              % Alg. 1, line 6: remember this pass
    R    = cov_R(S, VB, ul, c);             % R^(t) of the previous iteration, used to linearise (12), (16) (proofs in Sec. III)
    Rar  = R\c.ar0;                         % R^-1 a_r(theta_0)
    g    = real(c.ar0'*Rar);                % a_r^H R^-1 a_r, so that Theta = g a_t(theta_0) a_t(theta_0)^H
    sT   = real(c.at0'*S*c.at0);            % a_t^H (sum_j V_{j,B} V_{j,B}^H) a_t, DL power sent towards the target
    M = zeros(c.Nt);                        % (16): sum_j H_{j,B}^H U_{j,B} W_{j,B} U_{j,B}^H H_{j,B}
    F = [];                                 % (16): right-hand factors H^H U W of all DL users, side by side
    for j = dl                              % loop over DL users
        A = c.Hd{j}'*Ud{j};                 % H_{j,B}^H U_{j,B}
        M = M + A*Wd{j}*A';                 % add user j to the sum in the bracket of (16)
        F = [F, A*Wd{j}];                   %#ok<AGROW> [note] (16) prints H_{B,k}^H U_{B,k} W_{B,k}, which has L_k rows instead of N_t; the DL quantities are used
    end                                     % end of loop over DL users
    M = herm(M);                            % remove rounding error (M is Hermitian)
    Cu = cell(1,K);                         % bracket of (12) without the lambda and mu terms
    Fu = cell(1,K);                         % right-hand factor of (12)
    ru = cell(1,K);                         % H_{B,k}^H R^-1 a_r(theta_0), used in the mu term of (12)
    for k = ul                              % loop over UL users
        C = c.HB{k}'*(UB{k}*WB{k}*UB{k}')*c.HB{k};          % first term of (12), as printed: H_{B,k}^H U_{B,k} W_{B,k} U_{B,k}^H H_{B,k}
        for j = dl                          % loop over DL users
            A = c.Hu{j,k}'*Ud{j};           % H_{jk}^H U_{j,B}
            C = C + A*Wd{j}*A';             % second term of (12): sum_j H_{jk}^H U_{j,B} W_{j,B} U_{j,B}^H H_{jk}
        end                                 % end of loop over DL users
        Cu{k} = herm(C);                    % store the bracket (Hermitian)
        Fu{k} = c.HB{k}'*UB{k}*WB{k};       % right-hand factor of (12): H_{B,k}^H U_{B,k} W_{B,k}
        ru{k} = c.HB{k}'*Rar;               % H_{B,k}^H R^-1 a_r(theta_0)
    end                                     % end of loop over UL users
    upd = @(m) update_V(m, M, F, Cu, Fu, ru, g, sT, dl, ul, c);   % Alg. 1, line 9: (12), (16) as a function of mu
    [Vd1, VB1, g1] = upd(0);                % try mu = 0 (radar constraint (9b) not active)
    if g1 < c.gmin                          % (9b) violated: mu > 0 is needed (KKT conditions)
        scale = max(real(trace(M)), 1e-12)/(c.Nt*c.b0*g);   % natural size of mu (ratio of the terms in (16))
        muHi  = max(mu, 1e-4*scale);        % first trial value of mu
        ok = false;                         % flag: a feasible mu was found
        for q = 1:60                        % increase mu until (9b) holds
            [Vd1, VB1, g1] = upd(muHi);     % beamformers (12), (16) and SCNR (8) for this mu
            if g1 >= c.gmin                 % is (9b) satisfied?
                ok = true;                  % yes
                break;                      % stop increasing
            end                             % end of feasibility test
            if muHi > 1e9*scale, break; end % give up if mu becomes unreasonably large
            muHi = 4*muHi;                  % otherwise try a four times larger mu
        end                                 % end of the bracketing loop
        if ~ok, break; end                  % no feasible update: stop and keep the last feasible point
        muLo = 0;                           % lower end of the bracket for mu
        if q > 1, muLo = muHi/4; end        % the previous (infeasible) trial is a tighter lower end
        for q = 1:40                        % bisection: smallest mu with SCNR >= gamma_min (complementary slackness)
            if g1 <= c.gmin*(1 + p.scnrTol), break; end     % SCNR close enough to gamma_min
            if muLo > 0                     % both ends positive
                muM = sqrt(muLo*muHi);      % geometric mid-point
            else                            % lower end is zero
                muM = muHi/8;               % step down by a fixed factor
            end                             % end of mid-point choice
            [Vd2, VB2, g2] = upd(muM);      % beamformers and SCNR for the mid-point
            if g2 >= c.gmin                 % mid-point feasible?
                muHi = muM;                 % yes: it becomes the upper end
                Vd1 = Vd2;                  % keep its DL beamformers
                VB1 = VB2;                  % keep its UL beamformers
                g1 = g2;                    % keep its SCNR
            else                            % mid-point infeasible
                muLo = muM;                 % it becomes the lower end
            end                             % end of bracket update
            if muLo == 0 && muHi < 1e-12*scale, break; end  % mu has become negligible
        end                                 % end of bisection
        mu = muHi;                          % multiplier used as starting value in the next pass
    else                                    % (9b) already satisfied with mu = 0
        mu = 0;                             % constraint inactive
    end                                     % end of the search for mu
    Vd = Vd1;                               % Alg. 1, line 9: accept the new V_{k,B}
    VB = VB1;                               % Alg. 1, line 9: accept the new V_{B,k}
end                                         % end of the repeat loop of Algorithm 1
end                                         % end of wmmse_isac

% =======================================================================
function [Vd, VB, gam] = update_V(mu, M, F, Cu, Fu, ru, g, sT, dl, ul, c)
% Transmit beamformers (16) and (12) for a given radar multiplier mu
K  = c.K;                                   % number of users
Vd = cell(1,K);                             % new DL beamformers V_{k,B}
VB = cell(1,K);                             % new UL beamformers V_{B,k}
B  = M - mu*c.b0*g*(c.at0*c.at0');          % bracket of (16) without lambda I: sum(...) - mu |beta_0|^2 Theta
Vall = solve_lambda(herm(B), F, c.Pbs);     % (16) for all DL users, lambda chosen so that (9c) holds
n = 0;                                      % column counter
S = zeros(c.Nt);                            % new DL transmit covariance
for j = dl                                  % loop over DL users
    Vd{j} = Vall(:, n+(1:c.T));             % columns of user j: V_{j,B}
    n = n + c.T;                            % move to the next user's columns
    S = S + Vd{j}*Vd{j}';                   % add V_{j,B} V_{j,B}^H
end                                         % end of loop over DL users
for k = ul                                  % loop over UL users
    Bk = Cu{k} + mu*c.b0*sT*(ru{k}*ru{k}'); % bracket of (12) without lambda I: last term is mu |beta_0|^2 H^H R^-1 A (sum V V^H) A^H R^-1 H
    VB{k} = solve_lambda(herm(Bk), Fu{k}, c.Pue);           % (12) for user k, lambda chosen so that (9d) holds
end                                         % end of loop over UL users
gam = scnr(S, VB, ul, c);                   % radar SCNR (8) of the new beamformers
end                                         % end of update_V

% =======================================================================
function V = solve_lambda(B, F, P)
% V = (B + lambda I)^-1 F with the smallest lambda >= 0 such that tr(V V^H) <= P
[Q, d] = eig(B, 'vector');                  % eigendecomposition B = Q diag(d) Q^H
d   = real(d);                              % eigenvalues are real (B is Hermitian)
G   = Q'*F;                                 % right-hand side in the eigenbasis
phi = sum(abs(G).^2, 2);                    % energy of the right-hand side along each eigenvector
sc  = max(abs(d)) + eps;                    % scale of the eigenvalues
lo  = max(0, -min(d)) + 1e-12*sc;           % smallest lambda for which B + lambda I is positive definite
pw  = @(l) sum(phi./(d + l).^2);            % transmit power tr(V V^H) as a function of lambda
if pw(lo) <= P                              % power constraint met without extra lambda?
    lam = lo;                               % yes: lambda = 0 (complementary slackness)
else                                        % no: the power constraint is active
    hi = lo + sqrt(sum(phi)/P) + sc;        % a lambda that is certainly large enough
    for q = 1:60                            % bisection on lambda (in place of the modified Powell method [20])
        lam = 0.5*(lo + hi);                % mid-point
        if pw(lam) > P                      % too much power?
            lo = lam;                       % lambda must be larger
        else                                % power within the limit
            hi = lam;                       % lambda can be smaller
        end                                 % end of bracket update
        if hi - lo <= 1e-10*hi, break; end  % bracket small enough
    end                                     % end of bisection
    lam = hi;                               % take the feasible end
end                                         % end of the search for lambda
V = Q*(G./(d + lam));                       % V = (B + lambda I)^-1 F
end                                         % end of solve_lambda

% =======================================================================
function R = cov_R(S, VB, ul, c)
% Interference-plus-clutter covariance matrix R of (7), with sigma_B^2 = 1
R = eye(c.Nr);                              % (7): noise term sigma_B^2 I
for m = 1:numel(c.bC)                       % (7): loop over the clutter sources m in M
    R = R + c.bC(m)*real(c.atC(:,m)'*S*c.atC(:,m))*(c.arC(:,m)*c.arC(:,m)');   % (7): |beta_m|^2 A(theta_m) (sum V V^H) A^H(theta_m)
end                                         % end of loop over clutter sources
for i = ul                                  % (7): loop over the UL users i in U
    HV = c.HB{i}*VB{i};                     % H_{B,i} V_{B,i}
    R = R + HV*HV';                         % (7): H_{B,i} V_{B,i} V_{B,i}^H H_{B,i}^H
end                                         % end of loop over UL users
end                                         % end of cov_R

% =======================================================================
function gam = scnr(S, VB, ul, c)
% Radar SCNR with the MVDR receive beamformer, eq. (8)
R   = cov_R(S, VB, ul, c);                  % R of (7)
gam = c.b0*real(c.ar0'*(R\c.ar0))*real(c.at0'*S*c.at0);     % (8): |beta_0|^2 sum_j Tr(V_{j,B} V_{j,B}^H Theta)
end                                         % end of scnr

% =======================================================================
function r = sum_rate(Vd, VB, dl, ul, c)
% Objective (9a): sum of the UL rates (2) and the DL rates (4)
r = 0;                                      % rate accumulator
J = eye(c.Nr);                              % sigma_B^2 I plus all UL signals at the BS
for i = ul                                  % loop over UL users
    HV = c.HB{i}*VB{i};                     % H_{B,i} V_{B,i}
    J = J + HV*HV';                         % add H_{B,i} V_{B,i} V_{B,i}^H H_{B,i}^H
end                                         % end of loop over UL users
for k = ul                                  % loop over UL users
    HV = c.HB{k}*VB{k};                     % H_{B,k} V_{B,k}
    X  = HV*HV';                            % desired-signal covariance of user k
    r  = r + real(logdet(eye(c.Nr) + X/(J - X)));           % UL rate C_{B,k}, eq. (2)
end                                         % end of loop over UL users
S = zeros(c.Nt);                            % DL transmit covariance
for j = dl                                  % loop over DL users
    S = S + Vd{j}*Vd{j}';                   % sum_j V_{j,B} V_{j,B}^H
end                                         % end of loop over DL users
for k = dl                                  % loop over DL users
    HV = c.Hd{k}*Vd{k};                     % H_{k,B} V_{k,B}
    X  = HV*HV';                            % desired-signal covariance of user k
    Jk = c.Hd{k}*S*c.Hd{k}' + eye(c.L) - X; % interference from the other DL beams plus sigma_k^2 I, bracket of (4)
    for i = ul                              % loop over UL users
        HU = c.Hu{k,i}*VB{i};               % UL user i seen at DL user k (zero when (4) is used as printed)
        Jk = Jk + HU*HU';                   % add it to the interference
    end                                     % end of loop over UL users
    r  = r + real(logdet(eye(c.L) + X/Jk)); % DL rate C_{k,B}, eq. (4)
end                                         % end of loop over DL users
end                                         % end of sum_rate

% =======================================================================
function r = zf_rate(D, c, p)
% ZF baseline of Sec. IV for a fixed DL set D: pseudo-inverse beamformers, no iterations
K  = c.K;                                   % number of users
dl = find(D);                               % DL users
ul = find(~D);                              % UL users
r  = 0;                                     % sum rate (stays 0 in outage)
if isempty(dl), return; end                 % no DL signal -> no radar illumination -> outage
Vd = cell(1,K);                             % DL beamformers
VB = cell(1,K);                             % UL beamformers
sd = max(1, min(c.T, floor(c.Nt/numel(dl))));               % DL streams per user that N_t antennas can zero-force
Heff = [];                                  % stacked effective DL channel of all DL users
for k = dl                                  % loop over DL users
    [Uk, ~, ~] = svd(c.Hd{k});              % receive directions of user k
    Heff = [Heff; Uk(:,1:sd)'*c.Hd{k}];     %#ok<AGROW> strongest receive directions of user k
end                                         % end of loop over DL users
Vz = pinv(Heff);                            % ZF solution: pseudo-inverse of the channel matrix (as in Alg. 2, line 1)
Vz = Vz./sqrt(sum(abs(Vz).^2, 1));          % normalise every beam to unit power
Vz = sqrt(c.Pbs/size(Vz,2))*Vz;             % equal power per beam, total P_max^(BS), constraint (9c)
n = 0;                                      % column counter
S = zeros(c.Nt);                            % DL transmit covariance
for k = dl                                  % loop over DL users
    Vd{k} = Vz(:, n+(1:sd));                % beams of user k
    n = n + sd;                             % move to the next user's columns
    S = S + Vd{k}*Vd{k}';                   % add V_{k,B} V_{k,B}^H
end                                         % end of loop over DL users
for k = ul                                  % loop over UL users
    V = pinv(c.HB{k});                      % Alg. 2, line 1: pseudo-inverse of the UL channel
    V = V(:,1:c.T);                         % keep one column per data stream
    VB{k} = sqrt(c.Pue/p.Delta)*V/norm(V,'fro');            % Alg. 2, line 2: scale to P_max^(k)/Delta
end                                         % end of loop over UL users
if scnr(S, VB, ul, c) < c.gmin, return; end % (9b) not met by the ZF beams -> outage, zero rate
r = sum_rate(Vd, VB, dl, ul, c);            % sum rate (9a) of the ZF beamformers
end                                         % end of zf_rate

% =======================================================================
function A = herm(A)
% Hermitian part of a matrix (removes rounding error)
A = (A + A')/2;                             % average of the matrix and its conjugate transpose
end                                         % end of herm

% =======================================================================
function y = logdet(A)
% log det(A) in nat, computed from the eigenvalues
y = sum(log(eig(A)));                       % sum of the logarithms of the eigenvalues
end                                         % end of logdet
