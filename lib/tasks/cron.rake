require_relative '../shipx/common_rake_functions'
namespace :cron do
  desc "Archive Messages"
  task :archive_messages do
    log_time "running archiver script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/archive_messages.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Cancel Inactive Manifests"
  task :cancel_inactive_manifests,  [:service_provider_id,:number_of_days] => :environment do |t, args|
    log_time "running cancel Inactive manifests script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/cancel_inactive_manifests.rb'
    puts "Executing: ruby #{SCRIPT} #{args[:service_provider_id]} , cancel older than #{args[:number_of_days]} days"
    system "ruby #{SCRIPT} #{args[:service_provider_id]} #{args[:number_of_days]}"
  end

  desc "Delete Delayed Jobs attempts greater then 20"
  task :delete_old_delayed_jobs do
    log_time "running script for delete_all old delayed jobs"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/delete_old_delayed_jobs.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Delayed job health check notification"
  task :health_check_delayed_job do
    log_time "running script for dj health check notification"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/health_check_delayed_job_for_statistics.rb'
    system "ruby #{SCRIPT}"
  end


  desc "Archive CT Tasks"
  task :archive_ct_tasks do
    log_time "running archiver script for tasks"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/archive_ct_tasks.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Purge/Cancel Inactive Invoices"
  task :cancel_inactive_invoices,  [:company_id,:type,:retention_days] => :environment do |t, args|
    log_time "running cancel Inactive invoices script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/cancel_inactive_invoices.rb'
    puts "Executing: ruby #{SCRIPT} #{args[:company_id]} , cancel older than #{args[:retention_days]} days"
    system "ruby #{SCRIPT} #{args[:company_id]} #{args[:type]} #{args[:retention_days]}"
  end

  desc "Auto close tasks"
  task :auto_close_tasks_based_on_closure_time,  [:company_id] => :environment do |t, args|
    log_time "running Auto close tasks script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/auto_close_tasks_based_on_closure_time.rb'
    puts "Executing: ruby #{SCRIPT} #{args[:company_id]} , close task which has has closure time less than #{Time.current}"
    system "ruby #{SCRIPT} #{args[:company_id]}"
  end

  desc "Automatic Expiry of Market Vehicle after 48 hours"
  task :auto_expiry_market_vehicle do
    log_time "running script for automatic expiration of Market vehicle which is more than 48 hours"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/auto_expiry_market_vehicle.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Clean Up All Barcode Images Older then a day"
  task :clean_up_barcode_images, [:batch_size] => :environment do |t, args|
    single_thread t.name do
      t0 = Time.now
      log_time "running cleanup Barcode Images script - delete_records_older_than_in_days: 1, batch_size: #{args[:batch_size]}"
      SCRIPT = Rails.root.to_s + '/lib/cron_jobs/clean_up_barcode_images.rb'
      puts  "Executing: ruby #{SCRIPT} #{args[:batch_size]}"
      system "ruby #{SCRIPT} #{args[:batch_size]}"
      memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
      puts "Successfully Clean Up All Barcode Images |#{Time.now}|#{Time.now - t0}|#{memory_usage}"
    end
  end

  desc "Purge Manifests"
  task :purge_manifests do
    log_time "running manifest purge script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/purge_manifests_and_procurement_requests.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Generate Invoices"
  task :generate_invoices do |t|
    single_thread t.name do 
      log_start_time "running generate invoices script"
      SCRIPT = Rails.root.to_s + '/lib/cron_jobs/generate_invoices.rb'
      system "ruby #{SCRIPT}"
      log_end_time "running generate invoices script"
    end
  end

  desc "Expire Vehicle Availability"
  task :expire_vehicle_availabilities do
    log_time "running expire vehicle availability script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/expire_old_vehicle_availabilities.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Generate Attached Vehicle Order records for active attached vehicles"
  task :generate_avos do |t|
    single_thread t.name do
      log_start_time "running generate avo script"
      SCRIPT = Rails.root.to_s + '/lib/cron_jobs/generate_avos.rb'
      system "ruby #{SCRIPT}"
      log_end_time "running generate avo script"
    end
  end

## Comment code  as confirm with Rakesh sir and Varghese
  # desc "Delete 45 day old Audits"
  # task :delete_old_audits do
  #   log_time "running delete old audits script"
  #   SCRIPT = Rails.root.to_s + '/lib/cron_jobs/delete_old_audits.rb'
  #   system "ruby #{SCRIPT}"
  # end

  desc "auto deliver old consignments"
  task :auto_deliver_old_consignments do
    log_time "running auto deliver old consignments"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/auto_deliver_old_consignments.rb'
    system "ruby #{SCRIPT}"
  end

  desc "rebuild all xapian index"
  task :rebuild_xapian_index => :environment do
    log_start_time "building full index"
    #system "cd #{Rails.root.to_s}; RAILS_ENV=#{Rails.env} bundle exec rake xapian:rebuild_index models='Request Lr Company CompanyRelationship Challan PinCode Inventory Product Facility Manifest VehicleAvailability'"
    system "cd #{Rails.root.to_s}; RAILS_ENV=#{Rails.env} bundle exec rake xapian:rebuild_index"
    log_end_time "building full index"
  end

# hack: check for lock ahead of environment loading; have to do this way since lock needs process name as input
#  task :update_xapian_index => :environment do 
  desc "update xapian index"
  task :update_xapian_index  do |t|
    log_start_time "building incremental index"
    single_thread t.name do 
      Rake::Task[:environment].invoke
      Rake::Task['xapian:update_index'].invoke
      Rake::Task['rsync:xapian'].invoke
    end
    log_end_time "building incremental index"
  end

  desc "update xapian index new"
  task :update_xapian_index_new  do |t|
    log_start_time "building incremental index_new"
    single_thread t.name do 
      Rake::Task[:environment].invoke
      Rake::Task['xapian:update_index'].invoke
      Rake::Task['rsync:xapian'].invoke
    end
    log_end_time "building incremental index new"
  end

  desc "Execute and send saved reports with periodicity Custom"
  task :saved_reports_custom => :environment do |t|
    include_arr = ENV['include_company_ids'].split(',') if ENV['include_company_ids'].present?
    exclude_arr = ENV['exclude_company_ids'].split(',') if ENV['exclude_company_ids'].present?
    query = SavedReport.where(periodicity: 'custom')
    query = query.where('creator_company_id in (?)', include_arr) if include_arr.present?
    query = query.where('creator_company_id not in (?)', exclude_arr) if exclude_arr.present?
    query = query.order(:priority)

    log_start_time "sending saved reports custom"
    single_thread t.name do
      query.all.each { |saved_report|
        t0 = Time.now
        begin
          saved_report.saved_report_statistics.create(periodicity: "custom", start_time:t0, status:"processing")
          NotificationMailer.report(saved_report).deliver!
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "custom",status: "success", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Custom|SavedReport|#{saved_report.id}|Delivered #{saved_report.name} successfully|#{Time.now}|#{Time.now - t0}|#{memory_usage}"
        rescue Exception => e
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "custom",status: "failed", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Custom|SavedReport|#{saved_report.id}|Delivery of #{saved_report.name} failed becaues of Exception - #{e.inspect}|#{Time.now}|#{Time.now - t0}"
        end
        STDOUT.flush if defined?(STDOUT) && STDOUT.respond_to?(:flush)
      }
    end
    log_end_time "sending saved reports custom"
  end

  desc "Execute and send saved reports with periodicity DAILY"
  task :saved_reports_daily => :environment do |t|
    include_arr = ENV['include_company_ids'].split(',') if ENV['include_company_ids'].present?
    exclude_arr = ENV['exclude_company_ids'].split(',') if ENV['exclude_company_ids'].present?

    query = SavedReport.where(periodicity: SavedReport::DAILY)
    query = query.where('creator_company_id in (?)', include_arr) if include_arr.present?
    query = query.where('creator_company_id not in (?)', exclude_arr) if exclude_arr.present?
    query = query.order(:priority)

    log_start_time "sending saved reports daily"
    single_thread t.name do
      query.all.each { |saved_report|
        t0 = Time.now
        begin
          saved_report.saved_report_statistics.create(periodicity: "daily", start_time:t0, status:"processing")
          NotificationMailer.report(saved_report).deliver!
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "daily",status: "success", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Daily|SavedReport|#{saved_report.id}|Delivered #{saved_report.name} successfully|#{Time.now}|#{Time.now - t0}|#{memory_usage}"
         # end
        rescue Exception => e
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "daily",status: "failed", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Daily|SavedReport|#{saved_report.id}|Delivery of #{saved_report.name} failed becaues of Exception - #{e.inspect}|#{Time.now}|#{Time.now - t0}"
        end
        STDOUT.flush if defined?(STDOUT) && STDOUT.respond_to?(:flush)
      }
    end
    log_end_time "sending saved reports daily"
  end

  desc "Execute and send saved reports with periodicity WEEKLY"
  task :saved_reports_weekly => :environment do |t|
    include_arr = ENV['include_company_ids'].split(',') if ENV['include_company_ids'].present?
    exclude_arr = ENV['exclude_company_ids'].split(',') if ENV['exclude_company_ids'].present?

    query = SavedReport.where(periodicity: SavedReport::WEEKLY)
    query = query.where('creator_company_id in (?)', include_arr) if include_arr.present?
    query = query.where('creator_company_id not in (?)', exclude_arr) if exclude_arr.present?
    query = query.order(:priority)

    log_start_time "sending saved reports weekly"
    single_thread t.name do
      query.all.each { |saved_report|
        t0 = Time.now
        begin
          saved_report.saved_report_statistics.create(periodicity: "weekly", start_time:t0, status:"processing")
          NotificationMailer.report(saved_report).deliver!
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "weekly",status: "success", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Weekly|SavedReport|#{saved_report.id}|Delivered #{saved_report.name} successfully|#{Time.now}|#{Time.now - t0}|#{memory_usage}"
        rescue Exception => e
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: "weekly",status: "failed", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "Weekly|SavedReport|#{saved_report.id}|Delivery of #{saved_report.name} failed becaues of Exception - #{e.inspect}|#{Time.now}|#{Time.now - t0}"
        end
        STDOUT.flush if defined?(STDOUT) && STDOUT.respond_to?(:flush)
      }
    end
    log_end_time "sending saved reports weekly"
  end

  desc "Execute and send saved reports with periodicity"
  task :saved_reports_for_periodicity => :environment do |t|

    _periodicity = ENV["periodicity"]
    exit if _periodicity.blank?

    include_arr = ENV['include_company_ids'].split(',') if ENV['include_company_ids'].present?
    exclude_arr = ENV['exclude_company_ids'].split(',') if ENV['exclude_company_ids'].present?

    pcc = CategoryCode.where(name:_periodicity,category:"ReportPeriodicity").last
    exit unless pcc.present?
    query = SavedReport.where(periodicity: pcc.try(:name))
    query = query.where('creator_company_id in (?)', include_arr) if include_arr.present?
    query = query.where('creator_company_id not in (?)', exclude_arr) if exclude_arr.present?
    query = query.order(:priority)

    log_start_time "sending saved reports #{_periodicity}"
    single_thread "#{t.name}-#{_periodicity}" do
      query.all.each { |saved_report|
        t0 = Time.now
        begin
          saved_report.saved_report_statistics.create(periodicity: _periodicity, start_time:t0, status:"processing")
          NotificationMailer.report(saved_report).deliver!
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: _periodicity, status: "success", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "#{_periodicity}|SavedReport|#{saved_report.id}|Delivered #{saved_report.name} successfully|#{Time.now}|#{Time.now - t0}|#{memory_usage}"
        rescue Exception => e
          t1 = Time.now
          time_taken = (t1-t0).round(2)
          memory_usage = `ps -o vsz= -o rss= -p #{Process.pid}`.strip.split.join("|")
          saved_report.saved_report_statistics.create(periodicity: _periodicity,status: "failed", start_time:t0, end_time:t1, time_taken:time_taken, memory_usage:memory_usage)
          puts "#{_periodicity}|SavedReport|#{saved_report.id}|Delivery of #{saved_report.name} failed becaues of Exception - #{e.inspect}|#{Time.now}|#{Time.now - t0}"
        end
        STDOUT.flush if defined?(STDOUT) && STDOUT.respond_to?(:flush)
      }
    end
    log_end_time "sending saved reports #{_periodicity}"
  end

  desc "Autotrack consignments"
  task :autotrack_consignments => :environment do |t|
    log_start_time "autotracking consignments"
    single_thread t.name do
      Ct::TaskType.active.auto_trackable.each do |tsk_type|
        tsk_type.auto_trackable_tasks.each do |tsk|
          tsk.auto_track_offline
        end
      end
    end
    log_end_time "autotracking consignments"
  end

  desc "Auto trip creation"
  task :automatic_trip_creation => :environment do |t|
    log_start_time "automatic trip creation"
    single_thread t.name do
      ShipxCustomer.shipx_customers.each do |company|
        next unless company.is_a?(ServiceProvider)
        company.auto_create_trips!
      end
    end
    log_end_time "automatic trip creation"
  end

  desc "Record Fuel Price"
  task :record_fuel_price => :environment do |t|
    log_start_time "Record Fuel Price"
    single_thread t.name do
      FuelCharge.where("created_at <= ?", (Time.now - 12.months)).delete_all
      FuelPrice.record_fuel_price_offline
    end
    log_end_time "Record Fuel Price"
  end

  desc "Record Multiple Location Fuel Price"
  task :record_multi_loc_fuel_price => :environment do |t|
    log_start_time "Record Multiple Location Fuel Price"
    single_thread t.name do
      FuelPrice.record_avg_fuel_price_offline
    end
    log_end_time "Record Multiple Location Fuel Price"
  end

  desc "Auto Delete Barcode File"
  task :delete_old_barcode_files => :environment do |t|
    log_start_time "Auto Delete Barcode"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/delete_old_barcode_files.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Auto Delete Report File"
  task :delete_old_report_files => :environment do |t|
    log_start_time "Auto Delete Reports"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/delete_old_report_files.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Auto Suspend Expired Users"
  task :auto_suspend_expired_users, [:in_days] => :environment do |t, args|
    log_start_time "Auto Suspend Expired Users - Suspend older than #{args[:in_days]} days"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/auto_suspend_expired_users.rb'
    puts "Executing: ruby #{SCRIPT} #{args[:in_days]}"
    system "ruby #{SCRIPT} #{args[:in_days]}"
    log_end_time "Auto Suspend Expired Users"
  end

  desc "Purge Analytics Jobs"
  task :purge_analytics_jobs, [:delete_records_older_than_in_days, :batch_size] => :environment do |t, args|
    log_start_time "Purge Analytics Jobs - delete_records_older_than_in_days: #{args[:delete_records_older_than_in_days]}, batch_size: #{args[:batch_size]} "
    SCRIPT = Rails.root.to_s + "/lib/cron_jobs/purge_analytics_jobs.rb"
    puts  "Executing: ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    system "ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    log_end_time "Purge Analytics Jobs"
  end

  desc "Purge ApiMetadata Records"
  task :purge_api_metadata, [:delete_records_older_than_in_days, :batch_size] => :environment do |t,args|
    log_start_time "Purge ApiMetadata Records - delete_records_older_than_in_days: #{args[:delete_records_older_than_in_days]}, batch_size: #{args[:batch_size]} "
    SCRIPT = Rails.root.to_s + "/lib/cron_jobs/purge_api_metadata.rb"
    puts  "Executing: ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    system "ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    log_end_time "Purge ApiMetadata Records"
  end
  
  desc "Process Analytics Jobs"
  task :process_analytics_jobs, [:shipx_customer_id] => :environment do |t, args|
    log_start_time "Process Aanlytics jobs - shipx_customer_id: #{args[:shipx_customer_id]}"
    SCRIPT =  Rails.root.to_s + "/lib/dwh/process.rb"
    puts  "Executing: ruby #{SCRIPT} #{args[:shipx_customer_id]}"
    system "ruby #{SCRIPT} #{args[:shipx_customer_id]}"
    log_end_time "Process Aanlytics jobs - shipx_customer_id: #{args[:shipx_customer_id]}"
  end

  desc "Process Delete Analytics Jobs"
  task :process_delete_analytics_jobs, [:shipx_customer_id] => :environment do |t, args|
    log_start_time "Process Delete Aanlytics jobs - shipx_customer_id: #{args[:shipx_customer_id]}"
    SCRIPT =  Rails.root.to_s + "/lib/dwh/process_delete.rb"
    puts  "Executing: ruby #{SCRIPT} #{args[:shipx_customer_id]}"
    system "ruby #{SCRIPT} #{args[:shipx_customer_id]}"
    log_end_time "Process Delete Aanlytics jobs - shipx_customer_id: #{args[:shipx_customer_id]}"
  end


  desc "eway bill validity extension"
  task :eway_bill_validity_extension => :environment do |t|
    log_start_time "execution of validity extension"

    single_thread t.name do
      ci_ids = ConsignmentInvoice.ids_for_extendable_eway_bills

      ci_ids.each_slice(100).with_index do |_ids,i|
        _run_at = Time.current+(i*90).seconds
        puts "validity extension: ids #{_ids.inspect}"
        invoices = ConsignmentInvoice.where(id: _ids).all
        eway_apis = EwayApi.where(invoice_number: invoices.map(&:invoice_number),
                                   api_process_type: EwayApi::API_TYPE_EXTEND_VALIDITY,
                                   api_state: EwayApi::STATE_UNPROCESSED).all
        invoices.each do |ci|
          in_queue = eway_apis.detect { |e| e.eway_bill_number == ci.eway_bill_number && e.invoice_number == ci.invoice_number }.present?
          lr = ci.try(:lr)
          flag = lr.outsourced? && lr.outsourced_lr.try(:delivery_ba).try(:id).in?([6591, 473043, 18413])
          puts "validity extension: Skipping since eway ownership of delivery_ba #{ci.id}" if flag
          next if flag
          puts "validity extension: Skipping since Extension Job already in queue for #{ci.id}" if in_queue
          unless in_queue
            if SidekiqWorker.is_worker_active?(ConsignmentInvoiceExtendEwayValidityWorker)
              Rails.logger.info("Cron---eway_bill_validity_extension---ConsignmentInvoiceExtendEwayValidityWorker")
              ConsignmentInvoiceExtendEwayValidityWorker.set(queue: 'cygnet', wait_until: _run_at).perform_async(ci.id)
            else
              Rails.logger.info("Cron---eway_bill_validity_extension---DelayedJob")
              ci.send_later_with_options({queue: 'eway', run_at: _run_at}, :create_eway_record_for_extending_validity)
            end
          end
        end
      end
    end
    log_end_time "execution of validity extension"
  end

  desc "Update invoices for extend validity EwayApi records"
  task update_invoices_eway_bill_validity: :environment do
    lr_ids = EwayApi.where(
      api_process_type: EwayApi::API_TYPE_EXTEND_VALIDITY,
      api_state: EwayApi::STATE_UNPROCESSED,
      created_at: Date.today.beginning_of_day..Date.today.end_of_day
    ).pluck(:lr_id)

    puts "Update invoices for extend validity: EwayApi start: #{Time.now}"
    puts "Update invoices for extend validity: Found #{lr_ids&.size} LR(s) to update"

    current_user = User.find(1021299)
    puts "Update invoices for extend validity: Running updates as User ##{current_user.id} (#{current_user.try(:email)})"

    lr_ids.each do |lr_number|
      lr = Lr.find_by(id: lr_number)

      if lr.nil?
        puts "Update invoices for extend validity: No LR found for number #{lr_number}"
        next
      end

      params_lr = { ref1: lr&.ref1, ref2: lr&.ref2 }

      lr.consignment_invoices.each_with_index do |inv, idx|
        key = "DO#{inv.delivery_order_number}"
        params_lr[key] ||= {}
        params_lr[key][idx.to_s] = {
          "invoice_number"              => inv.invoice_number,
          "invoice_date"                => inv.invoice_date.strftime("%d-%b-%Y"),
          "invoice_value"               => inv.invoice_value.to_s,
          "cod_amount"                  => inv.cod_amount.to_s,
          "pickable_units"              => inv.pickable_units.to_s,
          "weight"                      => inv.weight.to_s,
          "weight_measure"              => inv.weight_measure.to_s,
          "volumetric_weight"           => inv.volumetric_weight.to_s,
          "consolidate_eway_bill_number"=> inv.consolidate_eway_bill_number.to_s,
          "eway_bill_number"            => inv.eway_bill_number.to_s,
          "eway_bill_expiry_date"       => inv.eway_bill_expiry_date.to_s,
          "added_by"                    => "manual",
          "eway_bill_status"            => inv.eway_bill_status || "not_required",
          "exempt_eway_bill_process"    => inv.exempt_eway_bill_process.to_s
        }
      end

      ci_attrs = params_lr.except(:ref1, :ref2, "ref1", "ref2")

      begin
        lr.ci_updations(ci_attrs, current_user)
        puts "Update invoices for extend validity: invoices for LR ##{lr.number} (id=#{lr.id})"
      rescue => e
        puts "Update invoices for extend validity: Failed to update LR ##{lr.number} (id=#{lr.id}) - #{e.message}"
      end
    end
    puts "Update invoices for extend validity EwayApi end: #{Time.now}"
    Delayed::Job.where(queue:"cygnet").where("last_error like '%E-way Bill can be extended before & after 8 hours%'").map{|i| i.destroy }
  end

  desc "Auto Recompute Eta"
  task auto_recompute_eta: :environment do |t|
    log_start_time "execution of eta auto-recomputation"
    processable_ids = EtaComputationJob.where(status: EtaComputationJob::STATUS_INITIAL).pluck(:id);
    single_thread t.name do
      processable_ids.each_slice(500) do |ids|
        EtaComputationJob.where(id: ids).all.map(&:trigger_eta_computation_offline)
      end
    end
    log_end_time "execution of eta auto-recomputation"
  end

  desc "Execute Scheduled Pulse"
  task execute_scheduled_pulse: :environment do |t|
    log_start_time "execute scheduled pulse"
    single_thread t.name do
      ScheduledPulse.joins(:pulse_config).
        where('periodicity = ? AND scheduled_pulses.is_active = true AND pulse_configs.is_active = true', ENV['periodicity']).all.
        each do |sp|
          if SidekiqWorker.is_worker_active?(NotificationMailerSendAdvancedReportWorker)
            Rails.logger.info("Cron---execute_scheduled_pulse---NotificationMailerSendAdvancedReportWorker---")
            NotificationMailerSendAdvancedReportWorker.set(queue: 'addnl').perform_async(sp.id)
          else
            Rails.logger.info("Cron---execute_scheduled_pulse---DelayedJob---")
            NotificationMailer.send_later_with_options({queue: 'reports'}, :send_advanced_report, sp)
          end
      end
    end
    log_end_time "execute scheduled pulse"
  end

# something weird. without this xapian rebuild is failing. Need to investigate
  desc "dummy"
  task :xapian_dummy => :environment do
    puts "this is a dummy task"
  end

  desc "Auto Cancel Pickup Requests"
  task :auto_cancel_pickup_requests, [:company_id] => :environment do |t, args|
    log_start_time "Auto Cancel Pickup Requests"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/auto_cancel_pickup_requests.rb'
    puts "Executing: ruby #{SCRIPT} #{args[:company_id]}"
    system "ruby #{SCRIPT} #{args[:company_id]}"
    log_end_time "Auto Cancel Pickup Requests"
  end

  desc "Auto Delete old Async Requests POD zips"
  task :auto_delete_old_async_requests_pod_zips, [:delete_records_older_than_in_days, :batch_size] => :environment do |t,args|
    log_start_time "Auto Delete Old Async Requests POD zips"
    SCRIPT = Rails.root.to_s + "/lib/cron_jobs/auto_delete_old_async_requests_pod_zips.rb"
    puts  "Executing: ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    system "ruby #{SCRIPT} #{args[:delete_records_older_than_in_days]} #{args[:batch_size]}"
    log_end_time "Auto Delete old Async Requests POD zips"
  end

  desc "Generate and upload the excel file to SFTP Server"
  task :generate_and_upload do
    log_time "running Generate and upload the excel file to SFTP Server script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/excel_tasks.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Push data to Sangti API"
  task :push_data_to_sangti do
    log_start_time "Start Sangti API call : #{Time.now}"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/push_data_sangti.rb'
    system "ruby #{SCRIPT}"
    log_end_time "END Sangti API call: #{Time.now}"
  end
end


  desc "Filtering the duplicate records"
  task :filter_dup_report => :environment do
    log_time "running generate report script"
    SCRIPT = Rails.root.to_s + '/lib/cron_jobs/filter_dup_report.rb'
    system "ruby #{SCRIPT}"
  end

  desc "Auto Insert Api Metadata Summary"
  task :auto_insert_apimetadata_summary => :environment do
    log_time "Insert Api Metadata Summary"
    ApiMetadataSummary.auto_insert_api_summarized_metadata
  end
