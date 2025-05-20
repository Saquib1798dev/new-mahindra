class MllRoutePlanningIntegration

    def initialize(company)
        @company = company
    end

    def plan_routes(lane_id, manifest_truck_category_list=[], manifest_date=Time.current, appointment_slot=nil)
        lane =  @company.lanes.find_by_id(lane_id)
        manifest_date =  Time.zone.parse(manifest_date.strftime('%d-%m-%Y %H:%M'))
        Rails.logger.warn("Lane is not Operational Lane or not configured for Route Planning or Origin Facility is not present .") unless lane.present? && lane.is_operation_lane? && lane.route_planning_required? && lane.origin_facility.present?
        return unless lane.present? && lane.is_operation_lane? && lane.route_planning_required? #&& lane.origin_facility.present?

        lane.update_attributes!(:route_planning_status => Lane::STATUS_IN_PROGRESS) if lane.route_planning_requested?
        
        _desc = "Route Planning In-Progress."
        _desc += " Start Time: #{manifest_date.strftime("%m-%e-%y %H:%M")}."
        lane.create_general_event({description: _desc, reported_by: "LOAD PLANNER"})
        lrs = lane.all_eligible_lrs(nil, manifest_date)
        lrs = lrs.reject {|x| x.on_hold?.present? }
        lrs = lrs.select{|lr| lr.ready_for_pickup_at <= manifest_date}
        if lrs.present?
            Rails.logger.info("LOAD PLANNER LRS PRESENT") 
        else
            Rails.logger.info("LOAD PLANNER LRS BLANK") 
        end
        update_lane(lane, "No Lrs Present.") unless lrs.present?
        return unless lrs.present?
        lr_ids = lrs.map(&:id)
        file_name = Time.now.to_i.to_s + ".csv"
        generate_csv(lr_ids, file_name)
        transfer_file(file_name)
        if SidekiqWorker.is_worker_active?(GetFileAndUpdateTripWorker)
            Rails.logger.info("MllRoutePlanningIntegration---plan_routes---GetFileAndUpdateTripWorker---")
            GetFileAndUpdateTripWorker.set(queue: 'load_planner', wait_until: 5.minutes.since).perform_async(lane.id, file_name, 1)
        else
            Rails.logger.info("MllRoutePlanningIntegration---plan_routes---DelayedJob---")
            send_later_with_options({ queue: 'load_planner', run_at: 5.minutes.since }, :get_file_and_update_trip, lane, file_name, 1)
        end   
        send_later_with_options({queue: 'load_planner', run_at: 5.minutes.since}, :get_file_and_update_trip, lane, file_name, 1)
    end

    def get_file_and_update_trip(lane, file_name, retry_count=1)
      if retry_count == 14
        lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED)
        lane.create_general_event({description: "Route Planning Completed: #{file_name} - No File Received for Planning", reported_by: "LOAD PLANNER"})
        return
      end
      files = get_all_files
      if files.present?
        download_and_create_trip(lane, files)
        lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED)
        lane.create_general_event({description: "Route Planning Completed: #{file_name}", reported_by: "LOAD PLANNER"})
        files.each{|file| File.delete("/tmp/" + file)}
      else
        up_time = retry_count <= 6 ? 5 : ( retry_count <= 9 ? 10 : 30)
        if SidekiqWorker.is_worker_active?(GetFileAndUpdateTripWorker)
            Rails.logger.info("MllRoutePlanningIntegration---get_file_and_update_trip---GetFileAndUpdateTripWorker---")
            GetFileAndUpdateTripWorker.set(queue: 'load_planner', wait_until: up_time.minutes.since).perform_async(lane.id, file_name, retry_count + 1)
        else
            Rails.logger.info("MllRoutePlanningIntegration---get_file_and_update_trip---DelayedJob---")
            send_later_with_options({ queue: 'load_planner', run_at: up_time.minutes.since }, :get_file_and_update_trip, lane, file_name, retry_count + 1)
        end
      end
    end

    def update_lane(lane, response_error)
        lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED) 
        lane.create_general_event({description: "Route Planning Failed. #{response_error}", reported_by: "LOAD PLANNER"})
    end

    def transfer_file(file_name)
        attachments = Hash.new
        attachments[file_name] = File.read("/tmp/#{file_name}")
        if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
            Rails.logger.info("custom-extension-ba_notifier sidekiq---SendCustomNotificationEmailWorker---")
          
            SendCustomNotificationEmailWorker.perform_async(
              "Lr",                                     # Class name as string
              Lr.id,                                    # Object ID
              ["MLLPRODUCT-IT@mahindralogistics.com"],  # Recipient email(s)
              "Load Planner Transfer",                  # Subject
              "PFA",                                    # Body
              attachments                               # Attachments
            )
          else
            Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
          
            CustomNotificationMailer.send_later_with_options(
              { queue: 'custom_mail' },
              :mail_with_attachments,
              Lr,
              ["MLLPRODUCT-IT@mahindralogistics.com"],
              "Load Planner Transfer",
              "PFA",
              attachments
            )
          end
          
        Net::SFTP.start("103.81.88.56","29001566",:password=>"verticle%123") do |sftp|
            sftp.upload("/tmp/" + file_name,"./LogiOpt/PROD_LIVE/Input/" + file_name)
        end
        File.delete("/tmp/" + file_name)
    end

    def generate_csv(lr_ids, file_name)
        CSV.open("/tmp/#{file_name}", "w+") do |csv|
            csv << ["OrderNo","ConsignorName","ConsigneeName","ConsignorCity","ConsigneeCity","ConsignorState","ConsigneeState","Weight","OrderDate","VolumetricWeight","VolumeCFT","ETA","ProductName","ProductQty","ProductType","CountOfCase","CaseType","CustomerName"]
            Lr.where(id: lr_ids).find_in_batches(:batch_size => 50) do |lrs|
                lrs.each do |lr|
                    lr.lr_contents.each do |lc|
                        category = lc.product_category_name.in?("2 to 8 (Refer Van / Air)", "15 to 25","15 to 25 (Refer Van / Air)") ? "Cold" : 
                                   lc.product_category_name == "Ambient" ? "NonCold" : ""
                        next if category.blank?
                        volume_cft = lc.product.try(:length).to_f * lc.product.try(:width).to_f * lc.product.try(:height).to_f
                        volume_cft = (volume_cft / 1728) * lc.units
                        csv << [lc.delivery_order_number, lr.consignor_company_name, lr.consignee_company_name, lr.consignor_city, lr.consignee_city, lr.consignor_state, lr.consignee_state, 
                        lc.unit_weight * lc.units, lr.ready_for_pickup_at.try(:strftime, "%Y-%m-%d"), volume_cft * 6, volume_cft, nil, 
                        lc.product.try(:name), lc.units, category, nil, nil, lr.shipper_name ]
                    end
                end
            end
        end
    end
    
    def download_and_create_trip(lane, files)
        #files = get_all_files
        valid_trips, rejected = fetch_trip_data_from_files(files)
        rejected = create_trips(lane, valid_trips, rejected)
        update_rejection_on_lrs(lane, rejected)
    end

    def create_trips(lane, valid_trips, rejected)
        valid_trips.each do |k, v|
            ids = []
            tc = TruckCategory.select{|a| a.name.match(Regexp.new(Regexp.escape(TranstechHelper.sanitize_xlsx_str(v[:vehicle_type]).to_s), true))}
            tc = tc.size == 1 ? tc.first.id : tc.size > 1 ? tc.detect{|tr| tr.name.to_s.downcase == v[:vehicle_type].downcase }.try(:id) : nil
            if tc.blank?
              v[:delivery_order_numbers].each do |_do|
                rejected[_do] = "Logifreight: Vehicle Type doesmt exist"
              end
              next
            end
            v[:delivery_order_numbers].map do |_do|
                ids << Lr.joins(:consignment_invoice).where(service_provider_id: lane.service_provider_id, consignment_invoices: {delivery_order_number: _do}).pluck(:id)
            end
            ids = ids.flatten.compact.uniq
            s_id = lane.service_provider.default_manifest_service_option_id(lane.id)
            date_string = v[:manifest_date]
            month, day, year = date_string.try(:split, '/').map(&:to_i)
            t_d = DateTime.new(year, month, day)
            trip_attrs = {reference_number: k, lane_id: lane.id, manifest_date: t_d, truck_category_id: tc, status: "active", 
                                        provided_service_option_id: s_id, service_provider_id: lane.service_provider_id, notes: v[:notes]}
            lr_attrs = ids.map{|id| {lr_id: id}}
            begin
              ManifestImportHelper.create_trip_from_planner_import(trip_attrs.with_indifferent_access, [], lr_attrs, lane.try(:shipper), lane.service_provider.primary_user)
           rescue Exception => e
               v[:delivery_order_numbers].each do |_do|
                rejected[_do] = "Logifreight: #{e.message}"
              end
           end
        end
        rejected
    end

    def update_rejection_on_lrs(lane, rejected)
        rejected.each do |k, v|
            lr = Lr.joins(:consignment_invoice).where(service_provider_id: lane.service_provider_id, consignment_invoices: {delivery_order_number: k}).last
            lr.create_general_event({description: v}) if lr.present?
        end
    end

    def get_all_files
        files = []
        Net::SFTP.start("103.81.88.56", "29001566", :password => "verticle%123") do |sftp|
            sftp.dir.entries("/Home/29001566/LogiOpt/PROD_LIVE/Output").each do |remote_file|
                next if remote_file.name.scan(/xlsx/).count == 0
                sftp.download!("/Home/29001566/LogiOpt/PROD_LIVE/Output/#{remote_file.name}", "/tmp/#{remote_file.name}") 
                files << remote_file.name
            end
        end
        files
    end

    def fetch_trip_data_from_files(files)
        rejected = Hash.new
        valid_trips = Hash.new
        archive_files = []
        files.each do |file|
            begin
                book = Roo::Excelx.new("/tmp/#{file}", file_warning: :ignore)
                header = book.row(1).map(&:downcase).map(&:parameterize).map(&:underscore)
                2.upto(book.last_row) do |line|  
                    if book.row(line)[header.index("status")] == "REJECTED"
                        rejected[book.row(line)[header.index("delivery_order_number")]] = book.row(line)[header.index("remarks")]
                    else
                        if valid_trips[book.row(line)[header.index("trip_reference")]].present?
                            valid_trips[book.row(line)[header.index("trip_reference")]][:delivery_order_numbers] << book.row(line)[header.index("delivery_order_number")]
                        else
                            valid_trips[book.row(line)[header.index("trip_reference")]] = {manifest_date: book.row(line)[header.index("trip_date")], 
                                                                                                                                                     vehicle_type: book.row(line)[header.index("vehicle_type")],
                                                                                                                                                     notes: book.row(line)[header.index("remarks")],
                                                                                                                                                     delivery_order_numbers: [book.row(line)[header.index("delivery_order_number")]]
                                                                                                                                                    }
                        end
                    end
                end
                archive_files << file
            rescue 
                Net::SFTP.start("103.81.88.56", "29001566", :password => "verticle%123") do |sftp|
                    sftp.upload!("/tmp/#{file}", "/Home/29001566/LogiOpt/PROD_LIVE/Error/#{file}") 
                    sftp.remove!("/Home/29001566/LogiOpt/PROD_LIVE/Output/#{file}")
                end
            end
        end
        Net::SFTP.start("103.81.88.56", "29001566", :password => "verticle%123") do |sftp|
            archive_files.each do |file|
                sftp.upload!("/tmp/#{file}", "/Home/29001566/LogiOpt/PROD_LIVE/Archive/#{file}") 
                sftp.remove!("/Home/29001566/LogiOpt/PROD_LIVE/Output/#{file}")
            end
        end
        [valid_trips, rejected]
    end
end