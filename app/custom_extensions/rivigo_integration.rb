class RivigoIntegration
  ACTION_AUTHENTICATION          = 'authentication'
  ACTION_BOOKING                 = 'booking'
  class << self
    def rivigo_params
      return @rivigo_params if @rivigo_params
      begin
        _params = YAML.load_file('app/custom_extensions/rivigo_attributes.yml')
      rescue
        puts("########## Unable to load Rivigo Params")
        _params = Hash.new
      end
      @rivigo_params = _params
      @rivigo_params
    end

    def rivigo_params_for(company_id)
      company_id.present? && rivigo_params[company_id.to_s.to_sym] || rivigo_params
    end

    def skip_ssl_validation(company_id)
      rivigo_params_for(company_id)[:skip_ssl_validation].nil? ? true : rivigo_params_for(company_id)[:skip_ssl_validation].present?
    end

    def access_token(company_id)
      access_token = ActiveRecord::Base.cache_read('rivigo_access_token', company_id)
      access_token = fetch_access_token(company_id) if access_token.blank? && Semaphorizer.semaphore_for!("rivigo_can_update_access_token", "true")
      access_token
    end

    def read_authorized_attribute(attr, company_id)
      rivigo_params_for(company_id)[attr.to_s.to_sym]
    end

    def header_with_basic_auth(company_id)
      { Authorization: read_authorized_attribute("auth_header", company_id) }
    end

    def authentication_hash(company_id)
      {
        "username" => read_authorized_attribute("username", company_id),
        "password" => read_authorized_attribute("password", company_id)
      }
    end

    def get_url_for(action, company_id)
      action_url = rivigo_params_for(company_id)[action.to_sym]
      return action_url if action_url.present?
      raise ShipxException.new("CYGNET: URL for #{action.to_s} not configured", self) unless action_url.present?
    end

    def fetch_access_token(company_id)
      auth_response = HttpSender.new(get_url_for(ACTION_AUTHENTICATION, company_id), skip_ssl_validation(company_id)).post_form(authentication_hash(company_id), header_with_basic_auth(company_id))
      Rails.logger.info("Rivigo API CALL: Executed AUTH call")


      if [200, 204].include?(auth_response.code.to_i)
        response_body            = JSON.parse(auth_response.body)
        payload = response_body["payload"]
        _access_token            = payload["access_token"]
        _expiry_time_in_minutes  = payload["expires_in"]
        token_expiry_in_seconds  = _expiry_time_in_minutes*60
        if Semaphorizer.semaphore_for!("rivigo_can_update_access_token", _access_token)
          Rails.logger.info("Rivigo AUTH NEW TOKEN: #{_access_token} expiry: #{_expiry_time_in_minutes} minutes, CompanyId: #{company_id}") if _access_token.present?
          ActiveRecord::Base.cache_write(token_expiry_in_seconds, 'rivigo_access_token', company_id, _access_token)
        end
        _access_token
      else
        Rails.logger.info("Rivigo AUTH TOKEN: Error - #{auth_response}")
        raise_error(auth_response)
      end
    end

    def raise_error(response)
      if response.code.to_i == 404
        err = "404:URL Not Found"
      else
        output = JSON.parse(response.body)
        err = "#{output['statusCode']} : #{output['status']} : #{output["errorMessage"]}"
      end
      raise ShipxException.new("Rivigo : #{err.presence || JSON.parse(response.body)}", self)
    end

    def booking(params)
      out_lr= params[:lr]
      lr = out_lr.outsourced_from_lr
      return if lr.shipper.company_ref1.blank?
      #return if lr.notes == "Transferred to Rivigo"
      company_id = out_lr.service_provider.try(:id)
      uri        = RivigoIntegration.get_url_for(ACTION_BOOKING, company_id)
      headers = {appUuid: RivigoIntegration.read_authorized_attribute("username", company_id), Authorization: "bearer #{RivigoIntegration.access_token(company_id)}"}
      res   = HttpSender.new(uri).post_json(json(lr).to_json, headers)
      Rails.logger.info("Rivigo BOOKING API JSON: #{json(lr).to_json} |  Response: #{lr.id} : #{res.body}")
      if res.code.to_i == 404
        raise ShipxException.new("Rivigo : #{err.presence || JSON.parse(res.body)}", self)
      end
      response = JSON.parse(res.body)
      if [200, 204].include?(res.code.to_i) && response["status"] != "FAILURE"
        lr.update_attributes(notes: "Transferred to Rivigo")
        lr.create_general_event({description: "MESPL Transfer Passed"}) 
      else
        lr.create_general_event({description: "MESPL Transfer Failed: #{response["errorMessage"]}"})
      end
    end
    
    def data_push(file_path, file_name, lr_ids, remote_path="")
      if lr_ids.flatten.compact.count == 0
        File.delete(file_path)
	return
      end
      remote_path = Lr.find_by_id(lr_ids.last).try(:shipper).try(:company_ref1) if remote_path.blank?
      return if remote_path.blank? || lr_ids.compact.blank?
      unless File.exists?(file_path)
        return send_lrs_from_ids(lr_ids, remote_path)
      end
      flag = false
      remote_file_name = "#{Time.now.try(:strftime, '%d%m%Y%H%M%S')}.csv"
      Rails.logger.info("RIVIGO SFTP TRANSFER #{file_name} => #{remote_path}")
      Net::SFTP.start("103.81.88.56","29001566",:password=>"verticle%123") do |sftp|
        if sftp.stat!("./MESPL/Prod/#{remote_path}")
          sftp.upload!(file_path,"./MESPL/Prod/#{remote_path}/#{remote_file_name}")
          flag = true
        end
      end
      Lr.where(id: lr_ids).update_all(notes: "Transferred to Rivigo") if flag
      File.delete(file_path)
    end

    def rivigo_report_to_sftp_specified_date
      ps_ids = Company.where(id: [2, 6600]).map(&:provided_service_options).flatten.uniq.select{|ps| ps.name.in?("HNS-Normal", "HNS-Premium")}.map(&:id).flatten.uniq.compact
      lrs = Lr.where(id: Lr.where(service_provider_id: 6600,
        created_at: (Time.now - 10.day).beginning_of_day..Time.now,
        provided_service_option_id: ps_ids).
        pluck(:outsourced_from_lr_id).uniq.compact).
        joins(:shipper).
        where("(notes is null or notes = '' or notes != ?) AND companies.company_ref1 is not null AND companies.company_ref1 != ''","Transferred to Rivigo").
        joins(:consignment_invoice).
        where("(consignment_invoices.invoice_number is not null AND consignment_invoices.invoice_number != '')
        AND (consignment_invoices.eway_bill_number is not null AND consignment_invoices.eway_bill_number != ''
        OR consignment_invoices.invoice_value < ?)", 50000).select(["transport_orders.id", "companies.company_ref1"])
      return if lrs.blank?
      lrs.group_by(&:company_ref1).each do |k,v|
        lr_ids = v.map(&:id)
        file_name = "#{Time.now.try(:strftime, '%d%m%Y%H%M%S')}.csv"
        file_path = "/tmp/#{file_name}"
        CSV.open(file_path, "w+") do |csv|
          csv << ["Grouping Id*", "Client Reference No", "Cnote", "Client Code*", "Total boxes*", "Gross Weight(Kg)", "Consignor Name*", "Consignor GSTIN", "Consignor PAN", "From address*", "From Address Floor No", "From Pin Code*", "Consignor Contact Name*", "Consignor Contact Person Number*", "Consignor email", "Consignee Name*", "Consignee GSTIN", "Consignee PAN", "To address*", "To Address Floor No", "To Pin Code*", "Consignee Contact Name*", "Consignee Contact Person Number*", "Consignee email", "Unit of Box Dimensions(IN/CM)", "Box length", "Box breadth", "Box height", "Box count (with this dimension)", "Invoice Number", "Invoice Value", "E-Waybill Number", "Payment Mode (PAID/TO_PAY)", "Payment Amount", "Packaging", "Contents", "Is Fragile", "Is Liquid", "Is Hazardous", "Is DACC", "Barcode List", "Scheduled Booking Date Time", "Delivery Type", "Appointment Id", "Appointment Date Time", "COD Applicable", "COD Type", "COD Amount", "COD In Favour Of"]
          Lr.where(id: lr_ids).find_in_batches(:batch_size => 50) do |lrs|
            lrs.each do |lr|
              lr.lr_contents.each do |lc|
                uom = lc.uom.present? && lc.length.present? ? (lc.uom == "inches" ? "IN" : "CM") : ""
                ci = ConsignmentInvoice.where(:lr_id => lr.id, :delivery_order_number => lc.delivery_order_number).try(:first)
                csv << [lr.number.to_s, lr.number.to_s, '', lr.shipper.try(:company_ref1), lr.total_units, lr.chargable_weight.to_f, lr.consignor_company_name, lr.consignor_address.try(:gst_no),
                 lr.consignor_address.try(:tin), lr.consignor_address.try(:city).presence || lr.consignor_city, "", lr.consignor_address.try(:pin).presence || lr.consignor_pin, lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignor_phone.to_s, "",
                 lr.consignee_company_name, lr.consignee_address.try(:gst_no),
                 lr.consignee_address.try(:tin), lr.consignee_address.try(:city).presence || lr.consignee_city, "", lr.consignee_address.try(:pin).presence || lr.consignee_pin, lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignee_phone.to_s, "",
                 uom, lc.length, lc.width, lc.height, lc.units, ci.try(:invoice_number), ci.try(:invoice_value), ci.try(:eway_bill_number).to_s,
                 lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY", "","","","","","","",lr.package_labels.try(:map){|p| p.first}.try(:join, ', '), "",
                 "","","","","","",""
                ]
              end
            end
          end
        end
        if SidekiqWorker.is_worker_active?(RivigoDataPushWorker)
          Rails.logger.info("RivigoDataPushWorker: pushing data via Sidekiq")
          RivigoDataPushWorker.perform_async(file_path, file_name, lr_ids, k.to_s)
        else
          Rails.logger.info("RivigoIntegration: fallback to DelayedJob")
          send_later(:data_push, file_path, file_name, lr_ids, k.to_s)
        end 
        #send_later(:data_push, file_path, file_name, lr_ids, k)
      end
    end

    def rivigo_report_to_sftp
      ps_ids = Company.where(id: [2, 6600]).map(&:provided_service_options).flatten.uniq.select{|ps| ps.name.in?("HNS-Normal", "HNS-Premium")}.map(&:id).flatten.uniq.compact
      lrs = Lr.where(id: Lr.where(service_provider_id: 6600,
        created_at: (Time.now - 3.day).beginning_of_day..Time.now,
        provided_service_option_id: ps_ids).
        pluck(:outsourced_from_lr_id).uniq.compact).
        joins(:shipper).
        where("(notes is null or notes = '' or notes != ?) AND companies.company_ref1 is not null AND companies.company_ref1 != ''","Transferred to Rivigo").
        joins(:consignment_invoice).
        where("(consignment_invoices.invoice_number is not null AND consignment_invoices.invoice_number != '')
        AND (consignment_invoices.eway_bill_number is not null AND consignment_invoices.eway_bill_number != ''
        OR consignment_invoices.invoice_value < ?)", 50000).select(["transport_orders.id", "companies.company_ref1"])
      return if lrs.blank?
      lrs.group_by(&:company_ref1).each do |k,v|
        lr_ids = v.map(&:id)
        file_name = "#{Time.now.try(:strftime, '%d%m%Y%H%M%S')}_#{k}.csv"
        file_path = "/tmp/#{file_name}"
        CSV.open(file_path, "w+") do |csv|
          csv << ["Grouping Id*", "Client Reference No", "Cnote", "Client Code*", "Total boxes*", "Gross Weight(Kg)", "Consignor Name*", "Consignor GSTIN", "Consignor PAN", "From address*", "From Address Floor No", "From Pin Code*", "Consignor Contact Name*", "Consignor Contact Person Number*", "Consignor email", "Consignee Name*", "Consignee GSTIN", "Consignee PAN", "To address*", "To Address Floor No", "To Pin Code*", "Consignee Contact Name*", "Consignee Contact Person Number*", "Consignee email", "Unit of Box Dimensions(IN/CM)", "Box length", "Box breadth", "Box height", "Box count (with this dimension)", "Invoice Number", "Invoice Value", "E-Waybill Number", "Payment Mode (PAID/TO_PAY)", "Payment Amount", "Packaging", "Contents", "Is Fragile", "Is Liquid", "Is Hazardous", "Is DACC", "Barcode List", "Scheduled Booking Date Time", "Delivery Type", "Appointment Id", "Appointment Date Time", "COD Applicable", "COD Type", "COD Amount", "COD In Favour Of"]
	  Lr.where(id: lr_ids).preload(:consignment_invoice, :lr_contents).find_in_batches(:batch_size => 50) do |lrs|
            lrs.each do |lr|
	      pc_ls = k == "MLLM0" ? lr.display_package_items.map(&:label).try(:join, ", ") : lr.package_labels.try(:map){|p| p.first}.try(:join, ', ')
	      if lr.canceled? || pc_ls.blank? || lr.consignment_invoice.detect{|c| c.invoice_number.blank? || (c.eway_bill_number.blank? && c.invoice_value.to_f > 50000)}.present? ||
	         lr.lr_contents.detect{|lc| lc.uom.blank? || !lc.dimensions_given?}.present? 
	         lr_ids = lr_ids - [lr.id]
		 next
	      end
              lr.lr_contents.each do |lc|
                uom = lc.uom.present? && lc.length.present? ? (lc.uom == "inches" ? "IN" : "CM") : ""
                ci = ConsignmentInvoice.where(:lr_id => lr.id, :delivery_order_number => lc.delivery_order_number).try(:first)
                csv << [lr.number.to_s, lr.number.to_s, '', lr.shipper.try(:company_ref1), lr.total_units, lr.chargable_weight.to_f, lr.consignor_company_name, lr.consignor_address.try(:gst_no),
                 lr.consignor_address.try(:tin), lr.consignor_address.try(:city).presence || lr.consignor_city, "", lr.consignor_address.try(:pin).presence || lr.consignor_pin, lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignor_phone.to_s, "",
                 lr.consignee_company_name, lr.consignee_address.try(:gst_no),
                 lr.consignee_address.try(:tin), lr.consignee_address.try(:city).presence || lr.consignee_city, "", lr.consignee_address.try(:pin).presence || lr.consignee_pin, lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignee_phone.to_s, "",
                 uom, lc.length, lc.width, lc.height, lc.units, ci.try(:invoice_number), ci.try(:invoice_value), ci.try(:eway_bill_number).to_s,
                 lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY", "","","","","","","",pc_ls, "",
                 "","","","","","",""
                ]
              end
            end
          end
        end
        if SidekiqWorker.is_worker_active?(RivigoDataPushWorker)
          Rails.logger.info("RivigoDataPushWorker: pushing data via Sidekiq")
          RivigoDataPushWorker.perform_async(file_path, file_name, lr_ids, k.to_s)
        else
          Rails.logger.info("RivigoIntegration: fallback to DelayedJob")
          send_later(:data_push, file_path, file_name, lr_ids, k.to_s)
        end        
      end
    end

    def send_lrs_from_ids(lr_ids, k)
      file_name = "#{Time.now.try(:strftime, '%d%m%Y%H%M%S')}_#{k}.csv"
      file_path = "/tmp/#{file_name}"
      CSV.open(file_path, "w+") do |csv|
        csv << ["Grouping Id*", "Client Reference No", "Cnote", "Client Code*", "Total boxes*", "Gross Weight(Kg)", "Consignor Name*", "Consignor GSTIN", "Consignor PAN", "From address*", "From Address Floor No", "From Pin Code*", "Consignor Contact Name*", "Consignor Contact Person Number*", "Consignor email", "Consignee Name*", "Consignee GSTIN", "Consignee PAN", "To address*", "To Address Floor No", "To Pin Code*", "Consignee Contact Name*", "Consignee Contact Person Number*", "Consignee email", "Unit of Box Dimensions(IN/CM)", "Box length", "Box breadth", "Box height", "Box count (with this dimension)", "Invoice Number", "Invoice Value", "E-Waybill Number", "Payment Mode (PAID/TO_PAY)", "Payment Amount", "Packaging", "Contents", "Is Fragile", "Is Liquid", "Is Hazardous", "Is DACC", "Barcode List", "Scheduled Booking Date Time", "Delivery Type", "Appointment Id", "Appointment Date Time", "COD Applicable", "COD Type", "COD Amount", "COD In Favour Of"]
        Lr.where(id: lr_ids).preload(:consignment_invoice, :lr_contents).find_in_batches(:batch_size => 50) do |lrs|
          lrs.each do |lr|
            pc_ls = k == "MLLM0" ? lr.display_package_items.map(&:label).try(:join, ", ") : lr.package_labels.try(:map){|p| p.first}.try(:join, ', ')
            if lr.canceled? || pc_ls.blank? || lr.consignment_invoice.detect{|c| c.invoice_number.blank? || (c.eway_bill_number.blank? && c.invoice_value.to_f > 50000)}.present? ||
               lr.lr_contents.detect{|lc| lc.uom.blank? || !lc.dimensions_given?}.present?
               lr_ids = lr_ids - [lr.id]
               next
            end
            lr.lr_contents.each do |lc|
              uom = lc.uom.present? && lc.length.present? ? (lc.uom == "inches" ? "IN" : "CM") : ""
              ci = ConsignmentInvoice.where(:lr_id => lr.id, :delivery_order_number => lc.delivery_order_number).try(:first)
              csv << [lr.number.to_s, lr.number.to_s, '', lr.shipper.try(:company_ref1), lr.total_units, lr.chargable_weight.to_f, lr.consignor_company_name, lr.consignor_address.try(:gst_no),
               lr.consignor_address.try(:tin), lr.consignor_address.try(:city).presence || lr.consignor_city, "", lr.consignor_address.try(:pin).presence || lr.consignor_pin, lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignor_phone.to_s, "",
               lr.consignee_company_name, lr.consignee_address.try(:gst_no),
               lr.consignee_address.try(:tin), lr.consignee_address.try(:city).presence || lr.consignee_city, "", lr.consignee_address.try(:pin).presence || lr.consignee_pin, lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name, lr.consignee_phone.to_s, "",
               uom, lc.length, lc.width, lc.height, lc.units, ci.try(:invoice_number), ci.try(:invoice_value), ci.try(:eway_bill_number).to_s,
               lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY", "","","","","","","",pc_ls, "",
               "","","","","","",""
              ]
            end
          end
        end
      end
      if SidekiqWorker.is_worker_active?(RivigoDataPushWorker)
        Rails.logger.info("RivigoDataPushWorker: pushing data via Sidekiq")
        RivigoDataPushWorker.perform_async(file_path, file_name, lr_ids, k.to_s)
      else
        Rails.logger.info("RivigoIntegration: fallback to DelayedJob")
        send_later(:data_push, file_path, file_name, lr_ids, k.to_s)
      end      
    end
end

  def json(lr)
    json = {
    "scheduledBookingDateTime"=>(lr.ready_for_pickup_at.to_f * 1000).to_i,
    "fromAddress"=>{"addressDetails"=>{
            "detailedAddress"=> lr.consignor_address.try(:full_name),
            "city"=> lr.consignor_address.try(:city),
            "pincode"=>lr.consignor_address.try(:pin),
            "latitude"=>lr.consignor_address.try(:lat),
            "longitude"=>lr.consignor_address.try(:lng),
            "floorNumber"=>1},
        "callDetails"=>{
            "name"=>lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name,
            "phone"=>lr.try(:consignor_phone),
            "email"=>lr.try(:consignor_email)
        },
        "companyDetails"=>{
            "companyName"=>lr.consignor_company_name,
            "GSTIN"=>lr.consignor_address.try(:gst_no),
            "PAN"=>lr.consignor_address.try(:tin)
        }
    },
    "individualBookingList"=>
    lr.lr_contents.map{ |lc|
        {
            "cnote"=>"",
            "toAddressList"=>[
                {
                    "addressDetails"=>{
                        "detailedAddress"=>lr.consignee_address.try(:full_name),
                        "city"=>lr.consignee_address.try(:city),
                        "pincode"=>lr.consignee_address.try(:pin),
                        "latitude"=>lr.consignee_address.try(:lat),
                        "longitude"=>lr.consignee_address.try(:lng),
                        "floorNumber"=>1
                    },
                    "callDetails"=>{
                        "name"=>lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name,
                        "phone"=>lr.consignee_phone,
                        "email"=>lr.consignee_email
                    },
                    "companyDetails"=>{
                        "companyName"=>lr.consignee_company_name,
                        "GSTIN"=>lr.consignee_address.try(:gst_no),
                        "PAN"=>lr.consignee_address.try(:tin),
                    }
                }
            ],
            "loadDetails"=>{
                "totalBoxes"=>lr.total_units,
                "weight"=> lr.weight,
                "volume"=>lr.volume,
                "unit"=>lc.uom == "inches" ? "IN" : "CM",
                "boxTypesList"=>[{"length"=> lc.length, "breadth"=>lc.width,"height"=>lc.height,"boxTypeCount"=>lc.units}],
                "invoicesList"=>lr.consignment_invoice.where(delivery_order_number: lc.delivery_order_number).map{|ci| {"invoiceNo"=>ci.invoice_number,"invoiceValue"=>ci.invoice_value,"ewaybillNumber"=>ci.eway_bill_number}},
                "barcodesList"=>lr.package_labels.try(:map){|p| p.first},
                "paymentMode" => lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY"
            }
        }
    },
    "clientCode"=>lr.shipper.try(:company_ref1)
    }
  end
end
