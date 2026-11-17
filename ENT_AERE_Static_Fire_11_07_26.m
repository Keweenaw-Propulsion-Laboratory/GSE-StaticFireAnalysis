filename = 'TEST_1.csv';
data = readtable(filename, 'VariableNamingRule','preserve');

time_s = data.("Time (ms)")/1000;
force_raw = data.("Force (lbf)");
tank_pressure = data.("Tank Pressure (bar)");
chamber_pressure = data.("Chamber Pressure (bar)");

% Constants
gravitational_constant = 9.80665;
diameter_throat = 0.0254;
area_throat = (pi * (diameter_throat^2));
diameter_exit = 0.0508;
area_exit = (pi * (diameter_exit^2));

ideal_propellant_mass = 0;
ideal_average_thrust_N = 1000;
ideal_total_impulse_Ns = 5000;
ideal_specific_impulse_s = 5000/(gravitational_constant*ideal_propellant_mass);
ideal_burn_duration_s = 5; 

propellant_weight_lbf = 11.13;
dry_weight_lb = 18.9;
wet_weight_lb = dry_weight_lb + propellant_weight_lbf;
propellant_mass_kg = 0.45359237 * propellant_weight_lbf;
dry_mass_kg = (dry_weight_lb * 4.44822)/9.80665;
wet_mass_kg = (wet_weight_lb * 4.44822)/9.80665;


% Determines window of primary burn duration 
% Chamber Pressure: (542.70, 547.75)
% Tank Pressure:    (542.50, 558.00)
% Force:            (542.70, 547.95)
pt_start = 542.70; 
pt_end = 547.95; 
p_burn_duration = pt_end - pt_start;
p_zoom_limits = [pt_start-2, pt_end+5];
p_burn_window = (time_s >= pt_start) & (time_s <= pt_end);

ft_start = 542.70; 
ft_end = 547.95;
timeShift = 0;
time_s_f = time_s + timeShift;
f_burn_duration = ft_end - ft_start;
f_zoom_limits = [ft_start - 2, ft_end + 5];
f_burn_window = (time_s_f >= ft_start) & (time_s_f <= ft_end);

% Corrects force data and finds pre-burn offset
pre_burn_idx = (time_s >= (pt_start - 3.0)) & (time_s <= (pt_start - 1.0));
force_offset = mean(force_raw(pre_burn_idx));
force_net = force_raw - force_offset;

% Formats data to burn window
t_burn_f = time_s_f(f_burn_window);
f_burn_net = force_net(f_burn_window);
f_burn_raw = force_raw(f_burn_window);
t_burn_p = time_s(p_burn_window);
tank_burn = tank_pressure(p_burn_window);
chamber_burn = chamber_pressure(p_burn_window);

% Max data calculations
[max_force_net, idx_f] = max(f_burn_net);
t_max_force = t_burn_f(idx_f);
[max_force_raw, idx_f] = max(f_burn_raw);
t_max_force_raw = t_burn_f(idx_f);
[max_tank_p, idx_tp] = max(tank_burn);
t_max_tank = t_burn_p(idx_tp);
[max_chamber_p, idx_cp] = max(chamber_burn);
t_max_chamber = t_burn_p(idx_cp);

% Average data and total impulse calculations
avg_force_net = mean(f_burn_net);
avg_force_raw = mean(f_burn_raw);
avg_tank_pressure = mean(tank_burn);
avg_chamber_pressure = mean(chamber_burn);
total_impulse_net = trapz(t_burn_f, f_burn_net);
total_impulse_raw = trapz(t_burn_f, f_burn_raw);

% Further combustion analysis
max_chamber_p_psi = max_chamber_p * 14.5038;
max_tank_p_psi = max_tank_p * 14.5038;
avg_chamber_pressure_psi = avg_chamber_pressure * 14.5038;
avg_tank_pressure_psi = avg_tank_pressure * 14.5038;
avg_chamber_pressure_pa = avg_chamber_pressure * 100000;
avg_tank_pressure_pa = avg_tank_pressure * 100000;

avg_force_net_N = avg_force_net * 4.44822;
avg_force_raw_N = avg_force_raw * 4.44822;
total_impulse_net_Ns = total_impulse_net * 4.44822;
total_impulse_raw_Ns = total_impulse_raw * 4.44822;

specific_impulse_net = total_impulse_net_Ns / (propellant_mass_kg * gravitational_constant);
specific_impulse_raw = total_impulse_raw_Ns / (propellant_mass_kg * gravitational_constant);

thrust_coefficient_net = avg_force_net_N / (avg_chamber_pressure_pa * area_throat);
thrust_coefficient_raw = avg_force_raw_N / (avg_chamber_pressure_pa * area_throat);

c_star_net = (specific_impulse_net * gravitational_constant)/(thrust_coefficient_net);
c_star_raw = (specific_impulse_raw * gravitational_constant)/(thrust_coefficient_raw);

mass_flow_net = (avg_chamber_pressure_pa * area_throat)/(c_star_net); 
mass_flow_raw = (avg_chamber_pressure_pa * area_throat)/(c_star_raw);

delta_v_net = specific_impulse_net * gravitational_constant * log(wet_mass_kg/dry_mass_kg);
delta_v_raw = specific_impulse_raw * gravitational_constant * log(wet_mass_kg/dry_mass_kg);

estimated_alt_net = (delta_v_net^2)/(2 * gravitational_constant);
estimated_alt_raw = (delta_v_raw^2)/(2 * gravitational_constant);

% Print data summary
fprintf('----------------------------------------------------\n');
fprintf('Static Fire Data Analysis:\n');
fprintf('----------------------------------------------------\n');
fprintf('Wet Mass:                    %.2f kg\n', wet_mass_kg);
fprintf('Dry Mass:                    %.2f kg\n', dry_mass_kg);
fprintf('Propellant Mass:             %.2f kg\n', propellant_mass_kg);
fprintf('----------------------------------------------------\n');
fprintf('Burn Start Time:             %.3f s\n', pt_start);
fprintf('Burn End Time:               %.3f s\n', pt_end);
fprintf('Active Burn Duration:        %.3f s\n', p_burn_duration);
fprintf('Pre-Burn Force Offset:       %.2f lbf\n', force_offset);
fprintf('----------------------------------------------------\n');
fprintf('Peak Net Thrust:             %.2f lbf (at %.3f s)\n', max_force_net, t_max_force);
fprintf('Peak Raw Force:              %.2f lbf (at %.3f s)\n', max_force_raw, t_max_force_raw);
fprintf('Average Net Thrust:          %.2f lbf\n', avg_force_net);
fprintf('Average Raw Force:           %.2f lbf\n', avg_force_raw);
fprintf('Total Impulse Net:           %.2f lbf*s\n', total_impulse_net);
fprintf('Total Impulse Raw:           %.2f lbf*s\n', total_impulse_raw);
fprintf('----------------------------------------------------\n');
fprintf('Peak Tank Pressure:          %.2f bar (at %.3f s)\n', max_tank_p, t_max_tank);
fprintf('Peak Tank Pressure:          %.2f psi (at %.3f s)\n', max_tank_p_psi, t_max_tank);
fprintf('Peak Chamber Pressure:       %.2f bar (at %.3f s)\n', max_chamber_p, t_max_chamber);
fprintf('Peak Chamber Pressure:       %.2f psi (at %.3f s)\n', max_chamber_p_psi, t_max_chamber);
fprintf('Average Tank Pressure:       %.2f bar\n', avg_tank_pressure);
fprintf('Average Tank Pressure:       %.2f psi\n', avg_tank_pressure_psi);
fprintf('Average Chamber Pressure:    %.2f bar\n', avg_chamber_pressure);
fprintf('Average Chamber Pressure:    %.2f psi\n', avg_chamber_pressure_psi)
fprintf('----------------------------------------------------\n');
fprintf('Specific Impulse Net:        %.2f s\n', specific_impulse_net);
fprintf('Specific Impulse Raw:        %.2f s\n', specific_impulse_raw);
fprintf('Thrust Coefficient Net:      %.4f\n', thrust_coefficient_net);
fprintf('Thrust Coefficient Raw:      %.4f\n', thrust_coefficient_raw);
fprintf('Characteristic Velocity Net: %.2f m/s\n', c_star_net);
fprintf('Characteristic Velocity Raw: %.2f m/s\n', c_star_raw);
fprintf('Mass Flow Rate Net:          %.4f kg/s\n', mass_flow_net);
fprintf('Mass Flow Rate Raw:          %.4f kg/s\n', mass_flow_raw);
fprintf('----------------------------------------------------\n');
fprintf('Delta V Net:                 %.3f m/s\n', delta_v_net);
fprintf('Delta V Raw:                 %.3f m/s\n', delta_v_raw);
fprintf('Estimated Altitude Net:      %.1f m\n', estimated_alt_net);
fprintf('Estimated Altitude Raw:      %.1f m\n', estimated_alt_raw);
fprintf('----------------------------------------------------\n');

% Data plotting
% Figure 1
figure('Name','Full Test Firing Data','Color','w','Position',[100,100,900,600]);
% Total Force Data Collected Graph
ax1 = subplot(2,1,1);
plot(time_s, force_raw, 'b-', 'LineWidth', 1.5);
ylabel('Raw Force (lbf)', 'FontWeight','bold');
title('Static Fire Test Data Analysis: Full Run', 'FontSize', 12);
legend('Raw Force (lbf)', 'Location','northwest');
grid on;
xlim([min(time_s), max(time_s)]);
% Total Pressure Data Collected Graph
ax2 = subplot(2,1,2);
plot(time_s, tank_pressure, 'r-', 'LineWidth', 1.5);
hold on;
plot(time_s, chamber_pressure, 'b-', 'LineWidth', 1.5);
hold off;
ylabel('Pressure (bar)', 'FontWeight','bold');
xlabel('Time (s)', 'FontWeight','bold');
legend('Tank Pressure (bar)','Chamber Pressure (bar)','Location','northwest');
grid on;
xlim([min(time_s), max(time_s)]);
linkaxes([ax1, ax2], 'x');

% Figure 2
figure('Name', 'Firing Event Analysis Zoom', 'Color', 'w', 'Position', [150, 150, 900, 600]);
% Burn-Localized Force Graph
ax3 = subplot(2, 1, 1);
plot(time_s_f, force_raw, 'b-', 'LineWidth', 1.5);
hold on;
xline(ft_start, '--g', 'LineWidth', 1.2, 'Label', 'Ignition', 'HandleVisibility', 'off');
xline(ft_end, '--g', 'LineWidth', 1.2, 'Label', 'Burnout', 'HandleVisibility', 'off');
ylabel('Net Force (lbf)', 'FontWeight', 'bold');
title(sprintf('Firing Event Analysis (Burn Duration: %.2f s, Total Impulse: %.1f lbf*s)', p_burn_duration, total_impulse_net), 'FontSize', 12);
plot(t_max_force_raw, max_force_raw, 'bo', 'MarkerFaceColor', 'b', 'DisplayName', sprintf('Max Force: %.2f lbf', max_force_raw));
legend('Net Force (lbf)','Max Force (lbf)','Location','northeast');
grid on;
xlim(p_zoom_limits);
% Burn-Localized Pressure Graph
ax4 = subplot(2, 1, 2);
plot(time_s, tank_pressure, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Tank Pressure');
hold on;
plot(time_s, chamber_pressure, 'b-', 'LineWidth', 1.5, 'DisplayName', 'Chamber Pressure');
xline(pt_start, '--g', 'LineWidth', 1.2, 'Label', 'Ignition', 'HandleVisibility', 'off');
xline(pt_end, '--g', 'LineWidth', 1.2, 'Label', 'Burnout', 'HandleVisibility', 'off');
plot(t_max_tank, max_tank_p, 'ro', 'MarkerFaceColor', 'r', 'DisplayName', sprintf('Max Tank: %.2f bar', max_tank_p));
plot(t_max_chamber, max_chamber_p, 'bo', 'MarkerFaceColor', 'b', 'DisplayName', sprintf('Max Chamber: %.2f bar', max_chamber_p));
hold off;
xlabel('Time (s)', 'FontWeight', 'bold');
ylabel('Pressure (bar)', 'FontWeight', 'bold');
legend('Location', 'northeast');
grid on;
xlim(p_zoom_limits);
linkaxes([ax3, ax4], 'x');