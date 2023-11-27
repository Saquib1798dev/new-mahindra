class Uiapi::SupplementaryServiceOrdersController < Uiapi::UiapisController
  #TODO: Add another permission to have access to create/edit and view service order. And add before_filter :only => [:method_name] {|c| c.authorize_filter(:privilege_name) }
  before_filter :validate_company, only: [:get_service_orders, :show, :create, :update, :get_service_order, 
                                          :get_cancelation_reason_codes, :search, 
                                          :get_facilities_for_self_and_customer, 
                                          :get_facilities_for_customer]
  before_filter :only => [:show, :get_service_orders, :get_attachments] {|c| c.authorize_filter(:view_supplementary_service_orders) }
  before_filter :only => [:create, :update] {|c| c.authorize_filter(:manage_supplementary_service_orders) }
  before_filter :only => [:get_vendor_supplementary_service_order_bill] {|c| c.authorize_filter(:view_procurement_charges, :edit_procurement_service_order_charges)}
  before_filter :only =>[:get_customer_supplementary_service_order_bill] {|c| c.authorize_filter(:view_charges, :edit_service_order_charges)}
  before_filter :get_bill, only: [:get_vendor_supplementary_service_order_bill, :get_customer_supplementary_service_order_bill]
  before_filter :get_service_order, only: [:show, :record_events, :start, :end, :execute, :cancel, 
                                          :update, :get_facility, :edit_hold_status, 
                                          :update_hold_status, :get_recoverable_list]
  
  include ApplicationHelper

  def show
   
    methods_to_return = [:customer_name, :service_provider_name, :provided_service_option_name, :provided_service_option_applicable_dates_mandatory, :service_category_name, :executed_facility_name, :facility_name, :status, 
                         :service_provided_to_customer, :service_provided_by_vendor, :service_billed_to_customer, :service_billed_by_vendor, :provided_for_summary, :provided_service_option_is_inter_branch,
                        :customer_facility_name, :holds_title, :service_is_credit_or_debit_note]
    methods_to_return += (1..5).map{|i| "service_label_for_ref_#{i}"}
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    tasks_methods = [:task_type_name, :task_facility]
    service_item_methods = [:allow_float_for_unit_type]
    provided_for_url = get_provided_for_url
    _can_start_execute_service = @customer.present? && @service_order.company_id != @customer&.id ? false : true
    
    respond_to do |format|
      if @service_order.present?
        service_order_json = @service_order.as_json(include:
                            { supplementary_service_order_lines: { include:{ service_item: {only: [:display_name, :unit_type], methods: service_item_methods } } },
                               events: { only: [:id, :eventable_type, :eventable_id, :event_type, :description,  :occurred_at] , methods: events_methods  },
                               ct_tasks: { only: [:id, :task_type, :created_at, :status, :execution_status, :closed_at], methods: tasks_methods},
                               holds: { only: [:id, :hold_type_id, :created_at, :entityable_id, :entityable_type, :remarks, :reason_code_id], methods: []},
                            }, methods: methods_to_return, root: :supplementary_service_order  )
        
        service_order_json[:supplementary_service_order][:vendor_supplementary_service_order_bill] = @service_order.vendor_supplementary_service_order_bill.as_json(include: { invoice: { only:[:status, :id] } }, only: [:id, :number]) if @service_order.vendor_supplementary_service_order_bill.present? && !@customer.present?
        service_order_json[:supplementary_service_order][:customer_supplementary_service_order_bill] = @service_order.customer_supplementary_service_order_bill.as_json(include: {invoice: { only:[:status, :id] } }, only: [:id, :number] ) if @service_order.customer_supplementary_service_order_bill.present? && !@service_provider.present?
        service_order_json[:supplementary_service_order]['provided_for_url'] = provided_for_url if provided_for_url.present?
        service_order_json[:supplementary_service_order]['can_start_execute_service'] = _can_start_execute_service 
        service_order_json[:supplementary_service_order]['can_customer_edit_service_order'] = @customer.present? && ((@service_order.service_provider_id.blank? && @service_order&.company_id == current_company&.shipx_customer&.id) || @service_order.company_id == @service_order.service_provider_id)
        service_order_json[:supplementary_service_order]['can_vendor_edit_service_order'] = @service_provider.present? && @service_order&.company_id == @service_order.customer_id 
        service_order_json[:supplementary_service_order]['show_hold_unlock_button'] = @service_order.show_unlock_hold_link
        service_order_json[:supplementary_service_order]['show_hold_button'] = @service_order.show_hold_link
        format.json { render json: service_order_json }
      else
        format.json {render json: {exception: {message: "Sorry, service order could not be found" } }, status: :not_found }
      end
    end    

  end

  def get_attachments
    so = SupplementaryServiceOrder.find_by_id(params[:id])
    if so.present?
      @attachments = so.attachments
      respond_to do |format|
        format.json {render json: {attachments: @attachments.map{|att| {attachment: {id: att.id, document_url: att.document_url, thumbnail_uri: att.thumbnail_uri, created_by: User.find_by_id(att.creator_id).try(:name), created_at: att.created_at, document_type: att.document_type, is_verified: att.is_verified, verifiable: Attachment::VERIFIABLE_DOC_TYPES.include?(att.document_type), verified_by: att&.verified_by, can_user_delete_attachment: current_user&.can_user_manage_attachment?(att) } } } } }
      end
    else
      format.json {render json: {exception: {message: "Sorry, attachments could not be found for this service order" } }, status: :not_found }
    end

  end

  def get_cancelation_reason_codes
     render json: {cancelation_reason_codes: SupplementaryServiceOrder.cancelation_reason_codes(current_company)} 
  end

  def get_vendor_supplementary_service_order_bill
    respond_to do |format|
      if @supplementary_service_order_bill.present?
        service_order_bill_json = @supplementary_service_order_bill.as_json(include:
                            { charge_line_items: { except: EXCLUDE_FIELDS_IN_API, methods: [:display_description, :is_penalty, :is_maximum_charge?] } ,
                              invoice: { only:[:status, :id] } }, only: [:id, :number, :payment_mode, :contract_id] , methods:[:contract_name, :edit_charge?, :recompute_charges?, :automatic_charge_computation_required?],
                              root: :supplementary_service_order_bill  )

        format.json { render json: service_order_bill_json }
      else
        format.json {render json: {exception: {message: "Sorry, vendor supplementary service order bill could not be found" } }, status: :not_found }
      end
    end    

  end

  def get_customer_supplementary_service_order_bill
    respond_to do |format|
      if @supplementary_service_order_bill.present?
        service_order_bill_json = @supplementary_service_order_bill.as_json(include:
                            { charge_line_items: { except: EXCLUDE_FIELDS_IN_API , methods: [:display_description, :is_penalty, :is_maximum_charge?] },
                              invoice: {only: [:status, :id]} }, only: [:id, :number, :payment_mode, :contract_id] , methods: [:contract_name, :edit_charge?, :recompute_charges?,:automatic_charge_computation_required?],
                              root: :supplementary_service_order_bill  )
        
      
        format.json { render json: service_order_bill_json }
      else
        format.json {render json: {exception: {message: "Sorry, customer supplementary service order bill could not be found" } }, status: :not_found }
      end
    end    
  end

  def get_percentage_unit_types
    render json: {percentage_unit_types: RatingRule.percentage_unit_types.map(&:singularize)}
  end

  def get_recoverable_list
    recoverable_list = []
    if @service_order.customer_supplementary_service_order_bill.present?
      recoverable_list << @service_order.number
    elsif @service_order.provided_for.is_a?(Lr)
      recoverable_list << @service_order.provided_for&.number
    elsif @service_order.provided_for.is_a?(Manifest) && @service_order.provided_for&.lrs.present?
      @service_order.provided_for&.lrs.map{|lr| recoverable_list << lr.number }
    end 
    render json:{recoverable_list: recoverable_list}
  end
 
  def search
    query_str = params[:q].to_s
    
    if current_company.shipx_customer?
      query_str = "company:#{current_company.id} " + query_str
    elsif @customer.present?
      query_str = "customer:#{current_company.id} " + query_str
    else
      query_str = "service_provider:#{current_company.id} " + query_str
    end 
    
    search = ActsAsXapian::Search.new([SupplementaryServiceOrder], query_str, limit: DEFAULT_SEARCH_PAGE_SIZE)
    @service_orders = search.results.collect{|result| result[:model]}&.compact&.sort_by{|obj| obj.id}&.reverse.presence || []
    
    @service_orders = @service_orders.select{|so| current_user.has_access?(so)} unless @service_orders.blank?
    count = @service_orders.present? ? @service_orders.size : 0
    respond_to do |format|
      format.json {render json: {service_orders: @service_orders.map{|so| {service_order: {id: so.id, 
        provided_service_option_id: so.provided_service_option_id,
        service_provider_id: so.service_provider_id,
        service_category_name: so.service_category_name,
        number: so.number,
        service: so.provided_service_option_name,
        status: so.status,
        date: so.date&.to_date,
        customer_name: so.customer_name,
        customer_reference: so.customer_reference,
        can_customer_edit_service_order: @customer.present? && ((so.service_provider_id.blank? && so.company_id == current_company&.shipx_customer&.id) || so.company_id == so.service_provider_id),
        can_vendor_edit_service_order: @service_provider.present? && so.company_id == so.customer_id,
        holds_present: so.show_unlock_hold_link,
        show_hold_link: so.show_hold_link,
        show_unlock_hold_link: so.show_unlock_hold_link,
        holds_title: so.holds_title,
        facility_id: so.facility_id } } }, count: count } }
    end
  end

  def fetch_service_orders
      _fids = TranstechHelper.sqlify(current_user.subscribed_facility_ids)
      query = []
    if current_company.shipx_customer?
      query = SupplementaryServiceOrder.where(company_id: current_company&.id,status: [SupplementaryServiceOrder::STATUS_CREATED, SupplementaryServiceOrder::STATUS_IN_PROGRESS])
      query = query.where('facility_id  IN (?) or (customer_facility_id IS NOT NULL AND customer_facility_id  IN (?))', _fids, _fids)     
    elsif @customer.present?
      query = SupplementaryServiceOrder.where(customer_id: current_company&.id, status: [SupplementaryServiceOrder::STATUS_CREATED, SupplementaryServiceOrder::STATUS_IN_PROGRESS])
      query = query.where('facility_id  IN (?) OR (customer_facility_id IS NOT NULL AND customer_facility_id  IN (?)) OR company_id = ? OR company_id = ?', _fids, _fids, current_company&.shipx_customer&.id, current_company_id)
    else
      query = SupplementaryServiceOrder.where(service_provider_id: current_company&.id, status: [SupplementaryServiceOrder::STATUS_CREATED, SupplementaryServiceOrder::STATUS_IN_PROGRESS])
      query = query.where('facility_id  IN (?) OR (customer_facility_id IS NOT NULL AND customer_facility_id  IN (?)) OR company_id = ? OR company_id = ?', _fids, _fids, current_company&.shipx_customer&.id, current_company_id)
    end
    query
  end

  def get_service_orders
    page = params[:page].presence.try(:to_i) || 1
    page_size = 30
    query = fetch_service_orders
    @service_orders =    query.order('id DESC')
                        .preload(holds: [:hold_type])
                        .includes([:customer, provided_service_option: [:service_option, provided_service: { service: :service_category } ]] )
                        .paginate(:page => page, :per_page => page_size) if query.present?
    
    @service_orders = @service_orders.presence || []
    count = query.size
    respond_to do |format|
      format.json {render json: {service_orders: @service_orders.map{|so| {service_order: {id: so.id, 
                                                                          provided_service_option_id: so.provided_service_option_id,
                                                                          service_provider_id: so.service_provider_id, 
                                                                          service_provider_name: so.service_provider_name, 
                                                                          vendor_reference: so.vendor_reference, 
                                                                          service_category_name: so.service_category_name, 
                                                                          number: so.number, 
                                                                          service: so.provided_service_option_name, 
                                                                          status: so.status, date: so.date&.to_date, 
                                                                          customer_name: so.customer_name, 
                                                                          customer_reference: so.customer_reference, 
                                                                          can_customer_edit_service_order: @customer.present? && ((so.service_provider_id.blank? && so.company_id == current_company&.shipx_customer&.id) || so.company_id == so.service_provider_id),
                                                                          can_vendor_edit_service_order: @service_provider.present? && so.company_id == so.customer_id,
                                                                          holds_present: so.holds.present?,
                                                                          show_hold_link: so.show_hold_link,
                                                                          show_unlock_hold_link: so.holds.present?,
                                                                          holds_title: so.holds_title,
                                                                          facility_id: so.facility_id
                                                                          } } }, count: count } }
    end
  end

  def get_facilities_for_self_and_customer
    customer_id = params[:customer_id].to_i
    service_provider_id = params[:service_provider_id].to_i
    company_id = params[:company_id].to_i if params[:company_id].present?
    facilities = current_user.subscribed_facilities
    pso_owner_company = current_company.shipx_customer
    # Note: listing current_user facilities and current user subscribed facility for customer  and vendor facilities only for shipx_customer.
    # for vendor login, we'll list vendor facilities and its shipx_customer facilities, same for customer login, we'll list customer facilities and his sp's facilities(viz shipx_customer)
    if current_company.shipx_customer?
      facilities += current_user.subscribed_customer_facilities_for_customer(Company.find_by_id(customer_id)) if current_company.customer_ids.include?(customer_id) && current_company.id != customer_id
      sp = current_company.vendors.find_by_id(service_provider_id.to_i) if service_provider_id.present?
      facilities += sp.facilities if sp.present? && current_company.id != sp.id
    elsif @customer.present?
      facilities += pso_owner_company.facilities if pso_owner_company&.customer?(current_company)
    else 
      facilities += current_user.subscribed_customer_facilities_for_customer(pso_owner_company) if pso_owner_company&.vendor?(current_company)
    end
    _facilities = facilities&.all&.flatten&.compact&.uniq
    render json: {facilities: _facilities&.map{|f| {facility: {id: f.id, name: f.name, company_id: f.company.id, company_name: f.company.name } } }, default_facility_id: current_user.primary_facility&.id}
  end

  def get_facilities_for_customer
    customer_id = params[:customer_id].to_i
    comp = Company.find_by_id(customer_id) if customer_id.present?
    comp = current_company.shipx_customer unless comp.present?
    facilities = comp.customer_company_branches_for_service_order
    render json: {facilities: facilities&.map{|f| {facility: {id: f.id, name: f.name, company_id: f.company.id, company_name: f.company.name } } }, default_facility_id: facilities&.first.id}
  end

  def get_service_items
    provided_service_option_id = params[:provided_service_option_id]
    pso = ProvidedServiceOption.find_by_id(provided_service_option_id)
    if pso.present? && current_company.shipx_customer == pso.provided_service&.service_provider
      service_items = pso.provided_service&.service_items
      render json: {service_items: service_items.select{|s| s.active}.map{|s| {service_item: {id: s.id, name: s.display_name, unit_type: s.unit_type, allow_float_for_unit_type: s.allow_float_for_unit_type} } } }
    else 
      render json: {service_items: []}
    end
  end

  def get_customers_for_pss
    provided_service_option_id = params[:provided_service_option_id]
    pso = current_company&.shipx_customer&.provided_supplementary_service_options.find_by_id(provided_service_option_id)
    pso_owner_company = current_company.shipx_customer
    if pso.present? && pso_owner_company.present?
      if current_company.shipx_customer? && pso_owner_company&.id == current_company&.id
        companies = pso.supplementary_service_providable_customers.map{|c| {company: {id: c[:company]&.id, name: c[:company]&.name, billed_to_customer: c[:billed_to_customer]}} }
      elsif pso_owner_company&.vendor?(current_company)
        companies = [company: {id: pso_owner_company.id, name: pso_owner_company.name, billed_to_customer: false}]
      else
        # This should happen if current company is a shipper. Even if worst case, send back her own info
        companies = [company: {id: current_company.id, name: current_company.name, billed_to_customer: pso.can_customer_be_billed_for_supplementary_service(current_company)} ]
      end
    else
      # Should not come here. But if it comes, send self back.
      companies = [company: {id: current_company.id, name: current_company.name, billed_to_customer: false} ]
    end
    render json: {companies: companies}
  end

  def get_vendors_for_pss
    provided_service_option_id = params[:provided_service_option_id]
    pso = current_company.shipx_customer&.provided_supplementary_service_options.find_by_id(provided_service_option_id)
    pso_owner_company = current_company.shipx_customer
    if pso.present?
      if current_company.shipx_customer? 
        companies = []
        companies = pso.vendors_to_provide_supplementary_services if pso.vendors_to_provide_supplementary_services.present?
        if current_user.search_across_facilities?
         companies = companies
        else
         companies = companies.select { |v| v[:company]&.subscribed_branches.blank? || [v[:company]&.subscribed_branches.map(&:id) & current_user.facility_ids].flatten.present? }
        end
        companies = companies.map{|v| {company: {id: v[:company]&.id, name: v[:company]&.name, billed_by_vendor: v[:billed_by_vendor] } } }
      elsif pso_owner_company&.primary_customer?(current_company)
        companies = [company: {id: pso_owner_company.id, name: pso_owner_company.name, billed_by_vendor: false } ]
      else
        companies = [company: {id: current_company.id, name: current_company.name, billed_by_vendor: pso.can_vendor_bill_for_provided_supplementary_service(current_company) } ]
      end
    else
      companies = [company: {id: current_company.id, name: current_company.name, billed_by_vendor: false } ]
    end
    if companies.present?
      render json: {companies: companies}
    else
      render json: {"companies": []}.to_json
    end
  end

  def get_pss_for_category
    service_category_name = params[:service_category_name]
    provided_for_type = params[:provided_for_type]
    provided_for_id = params[:provided_for_id]
    service_option_ids = ServiceCategory.find_by_name(service_category_name)&.services&.includes(:service_options)&.map{|s| s.service_option_ids}&.flatten
    pso_owner_company = current_company.shipx_customer
    if current_company.is_a?(ServiceProvider)
      provided_service_options = pso_owner_company&.provided_supplementary_service_options.includes(:provided_service).where("provided_services.is_credit_debit_note_service = ?", false).where(service_option_id: service_option_ids).where(is_disabled: false)
      provided_service_options =  provided_service_options.select{|pso| pso.can_vendor_provide_provided_supplementary_service(current_company)} if pso_owner_company.present? && pso_owner_company != current_company && pso_owner_company&.vendor?(current_company) #do this only for vendor logins
    elsif current_company.is_a?(Shipper)
      provided_service_options = pso_owner_company&.provided_supplementary_service_options.includes(:provided_service).where("provided_services.is_credit_debit_note_service = ?", false).where(service_option_id: service_option_ids).where(is_disabled: false)
      provided_service_options =  provided_service_options.select{|pso| pso.can_customer_be_provided_supplementary_service(current_company)} if pso_owner_company.present? && pso_owner_company != current_company && pso_owner_company&.primary_customer?(current_company) #do this only for customer logins
    end
    
    if provided_service_options.present?
      render json: {provided_service_options: provided_service_options.as_json(only: [:id, :custom_name], 
                                     methods: [:provided_to_customer, :billed_to_customer, :provided_by_vendor, :billed_by_vendor, :applicable_date_mandatory, 
                                     :label_for_ref_1, :label_for_ref_2, :label_for_ref_3, :label_for_ref_4, :label_for_ref_5, :is_inter_branch, :is_credit_debit_note_service ], 
                                     root: 'provided_service_option')}
    else
      render json: {"provided_service_options": []}.to_json
    end
  end

  def get_facility
    respond_to do |format|
      if @service_order.present?
        format.json {render json: @service_order&.facility, root: 'facility' }
      else
        format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def record_events
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    respond_to do |format|
      if @service_order.present?
       @service_order.generate_supplementary_service_order_event!({event_type: Event::GENERAL, description: params[:event][:description], event_location_facility_id: params[:event][:event_location_facility_id], reported_by: params[:event][:reported_by], occurred_at: params[:event][:occurred_at]})
        if @service_order.errors.present?
          format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
        else
          format.json {render json: @service_order.events.as_json(only: [:id, :eventable_type, :eventable_id, :event_type, :description, :occurred_at], methods: events_methods), root: 'events' }
        end
      else
        raise "Service Order not found"
      end
    end
  end

  def start
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    respond_to do |format|
      if @service_order.present?
        @service_order.start_service_order!(params[:event][:description], params[:event][:occurred_at])
        if @service_order.errors.present?
          format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
        else
          format.json {render json: @service_order.as_json(include:
                            { events: { only: [:id, :eventable_type, :eventable_id, :event_type, :description,  :occurred_at] , methods: events_methods  }
                             }, only: [:status, :start_date]), root: 'supplementary_service_order' }
        end
      else 
        raise "Service Order not found"
      end
    end
  end

  def end
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    respond_to do |format|
      if @service_order.present?
        @service_order.end_service_order!(params[:event][:description], params[:event][:occurred_at])
        if @service_order.errors.present?
            format.json {render json: {exception: @service_order.errors.full_messages }, status: :unprocessable_entity }
        else
          format.json {render json: @service_order.as_json(include:
                            { events: { only: [:id, :eventable_type, :eventable_id,:event_type, :description,  :occurred_at] , methods: events_methods  }
                             }, only: [:status, :actual_completion_date, :start_date]), root: 'supplementary_service_order' }
        end
      else 
        raise "Service Order not found"
      end
    end
  end

  def cancel
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    service_order = current_user.supplementary_service_orders.find_by_id(params[:id].to_i)
    respond_to do |format|
      if @service_order.present?
        @service_order.cancel_service_order!(params[:event][:description], params[:event][:occurred_at], params[:event][:cancelation_reason])
        if @service_order.errors.present?
          format.json {render json: {exception: @service_order.errors.full_messages }, status: :unprocessable_entity }
        else
          format.json {render json: @service_order.as_json(include:
                            { events: { only: [:id, :eventable_type, :eventable_id, :event_type, :description,  :occurred_at] , methods: events_methods  }
                             },only: [:status]), root: 'supplementary_service_order' }
        end
      else 
        raise "Service Order not found"
      end
    end
  end

  def execute
    events_methods = [:reported, :location, :recorded_by, :recorded_at]
    service_item_methods = [:allow_float_for_unit_type]
    service_order_params = params[:supplementary_service_order_lines_attributes] if params[:supplementary_service_order_lines_attributes].present?
    service_order_params.each{|line|
      line['units_completed'] = line['units'].to_f - line['units_remaining'].to_f
    }
    service_order_params.each do |line| 
        line.delete('allow_float')
        line.delete('service_item')
        line.delete('units_remaining')
    end

    executed_at = params[:event][:occurred_at] || DateTime.now
   
    respond_to do |format|
      if @service_order.present? && @service_order.execute_service_order!(service_order_params, '', executed_at)
        @service_order.end_service_order!("All line items executed!", executed_at) if !@service_order.errors.present? && checkIfTaskComplete(@service_order)
        if @service_order.errors.present?
          format.json {render json: {exception:  @service_order.errors.full_messages}, status: :unprocessable_entity }
        else
          format.json {render json: @service_order.as_json(include:
                          { supplementary_service_order_lines: {include:{ service_item: {only: [:display_name, :unit_type], methods: service_item_methods } } },
                            events: { only: [:id, :eventable_type, :eventable_id, :event_type, :description,  :occurred_at] , methods: events_methods  }
                           }, methods: [:status, :actual_completion_date, :start_date] ), root: :supplementary_service_order }
        end
      else
        format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def create
    service_order_params = params[:supplementary_service_order][:supplementary_service_order_lines_attributes].nil? ? params[:supplementary_service_order].except(:supplementary_service_order_lines_attributes) : params[:supplementary_service_order]
    @supplementary_service_order = SupplementaryServiceOrder.new(service_order_params)
    @supplementary_service_order.company = current_company.shipx_customer
    @supplementary_service_order.facility = @supplementary_service_order.get_facility(current_user)
    respond_to do |format|
      if @supplementary_service_order.save
        format.json {render json: @supplementary_service_order, status: :created}
      else
        format.json {render json: {exception: @supplementary_service_order.errors.full_messages  }, status: :unprocessable_entity }
      end
    end
  end

  def update
      service_order_params = params[:supplementary_service_order][:supplementary_service_order_lines_attributes].nil? ? params[:supplementary_service_order].except(:supplementary_service_order_lines_attributes) : params[:supplementary_service_order]
      has_executed_facility_id_changed = service_order_params[:executed_facility_id] != @service_order&.executed_facility_id ? true : false
      respond_to do |format|
          if @service_order.present?
             if @service_order.update_attributes(service_order_params)
                @service_order.facility = @service_order.get_facility(current_user) if has_executed_facility_id_changed
                if @service_order.save
                  format.json{render json: @service_order, status: 200 }
                else
                 format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
                end
             else
              format.json {render json: {exception:  @service_order.errors.full_messages }, status: :unprocessable_entity }
             end
          else
            format.json {render json: {exception: {message: "Service Order not Found!" } }, status: :unprocessable_entity }
          end
      end
  end

  def get_provided_for_detail
    pso = current_company&.shipx_customer&.provided_supplementary_service_options.find_by_id(params[:provided_service_option_id]) if params[:provided_service_option_id].present?
    pso_owner_company = current_company&.shipx_customer
        
    respond_to do |format|
      if params[:id].present?
        @supplementary_service_order = current_user.supplementary_service_orders.find_by_id( params[:id])
        provided_for = @supplementary_service_order.provided_for
      elsif params[:provided_for_id].present? && params[:provided_for_type].present?
        provided_for = SupplementaryServiceOrder.get_provided_for(params[:provided_for_type], params[:provided_for_id], nil, current_company)
      end
      if provided_for.present?
        number = provided_for&.number || provided_for&.id
        id = provided_for.id
        case 
        when provided_for.is_a?(TransportOrder) || provided_for.is_a?(Quote)
          if pso.present?
            if pso.can_customer_be_provided_supplementary_service(provided_for&.shipper) 
              customer_array = [provided_for&.shipper]
            else
              customer_array = [pso&.provided_service&.service_provider]
            end
            customer_array << provided_for&.consignor_company if provided_for&.consignor_company.present? &&
                                                                provided_for&.shipx_customer&.primary_customer?(provided_for&.consignor_company) &&
                                                                pso.can_customer_be_provided_supplementary_service(provided_for&.consignor_company)
            customer_array << provided_for&.consignee_company if provided_for&.consignee_company.present? &&
                                                                provided_for&.shipx_customer&.primary_customer?(provided_for&.consignee_company) &&
                                                                pso.can_customer_be_provided_supplementary_service(provided_for&.consignee_company)
          else
            customer_array = [pso_owner_company]
          end
          customers = customer_array.uniq.map{|c| {customer: {id: c.id, name: c.name, should_be_default_option: customer_array.uniq.size == 1} } }
        when provided_for.is_a?(Vehicle) 
          customers = [customer: {id: current_company&.shipx_customer.id, name: current_company&.shipx_customer.name, should_be_default_option: true} ]
        when provided_for.is_a?(Manifest)
          customers_to_be_provided_for = provided_for&.trip_order.present? ? [provided_for&.trip_order&.shipper] : (provided_for&.lane&.shipper.present? ? [provided_for&.lane&.shipper] : provided_for&.lane&.shippers)
          customers = customers_to_be_provided_for.select{|c| pso.can_customer_be_provided_supplementary_service(c)} if customers_to_be_provided_for.present?
          customers = customers.map{|c| {customer: {id: c.id, name: c.name, should_be_default_option: customers_to_be_provided_for.length ==1}}} if customers.present?
          if customers.blank?
            if pso.present? && pso_owner_company.present?
              if current_company.shipx_customer? && pso_owner_company&.id == current_company&.id
                customers = pso.supplementary_service_providable_customers.map{|c| {customer: {id: c[:company]&.id, name: c[:company]&.name, should_be_default_option: c[:company]&.id == pso&.provided_service&.service_provider_id } } }
              elsif pso_owner_company&.vendor?(current_company)
                customers = [customer: {id: pso_owner_company.id, name: pso_owner_company.name, should_be_default_option: true}]
              else
                # This should happen if current company is a shipper. Even if worst case, send back her own info
                customers = [customer: {id: current_company.id, name: current_company.name, should_be_default_option: true} ]
              end
            else
              # Should not come here. But if it comes, send self back.
              customers = [customer: {id: current_company.id, name: current_company.name, should_be_default_option: true }]
            end
          end
        end
        provided_for_type = provided_for&.class&.base_class&.name
        provided_for_summary = provided_for.service_order_display_string
        url = case 
              when provided_for.is_a?(Quote)
                pickup_request_url(id)
              when provided_for.is_a?(Lr)
                consignment_url(id)
              when provided_for.is_a?(Vehicle)
                vehicle_url(id)
              when provided_for.is_a?(Manifest)
                manifest_url(id)
              when provided_for.is_a?(Challan)
                procurement_challan_url(provided_for.response_id, provided_for)
              else
                nil
              end
        format.json { render json: {provided_for: {id: id, provided_for_type: provided_for_type, number: number, customers: customers, url: url, provided_for_summary: provided_for_summary} } }
      else
        format.json { render json: {exception: {message: "Unable to find requested for" } }, status: :unprocessable_entity}
      end
    end

  end

  def checkIfTaskComplete(service_order)
    #all line items iterated and then checked it
    taskComplete = true
    service_order.supplementary_service_order_lines.each do |line|
      return !taskComplete if line.units.to_f != line.units_completed.to_f
    end
    taskComplete
  end

  #all the validations and before filters to be done here
  def validate_company
    @company = current_company.shipx_customer if @company.blank?
    @customer = current_company if @customer.blank? && !current_company.shipx_customer? && @company.primary_customer?(current_company)
    @service_provider = current_company if @service_provider.blank? && !current_company.shipx_customer? && !@customer.present? && @company.vendor?(current_company)
  end

  def edit_hold_status
    common = @service_order
    entityable_type = fetch_parent_class_name(common)
    entity_type = params[:entity_type].presence || entityable_type
    @hold_types = HoldType.fetch_entity(entity_type)
    if params[:unlock] == "true"
      @hold_types = @hold_types.joins(:holds).where("holds.entityable_id = ?",params[:id]).select("hold_types.*, holds.id as hold_id")
    else
      @hold_types = @hold_types - @service_order.holds.map(&:hold_type)
    end
    respond_to do |format|
      format.json {render json: {hold_types: @hold_types.as_json({:entity_id => params[:id]} ) } }
    end
    
  end

  def update_hold_status
   events_methods = [:reported, :location, :recorded_by, :recorded_at]
    respond_to do |format|
      begin
        params[:current_user_id] = current_user.id
        if params[:unlock] == "true" && Hold.selected_hold_in_use?(params)
          format.json { render json: {exception: {message: "Unable to remove hold, Please complete the task." } }, status: :unprocessable_entity}
        elsif params[:hold_type].key?(:ids) || params[:unlock] == "true"
          Hold.hold_status_updation(params)
        else
          format.json { render json: {exception: {message: "Please select atleast one hold type to put on hold." } }, status: :unprocessable_entity}
        end
      rescue Exception => e
        format.json { render json: {exception: {message: "#{e.to_s}" } }, status: :unprocessable_entity}
      end
      format.json {render json: @service_order.as_json(include:
                          { events: { only: [:id, :eventable_type, :eventable_id, :event_type, :description,  :occurred_at] , methods: events_methods  }
                          }, methods: [:status, :show_hold_link, :show_unlock_hold_link, :holds_title] ), root: :supplementary_service_order }
    end
  end

  private

  def get_bill
    @supplementary_service_order_bill = SuppServiceOrderBill.find(params[:bill_id])
    @service_order = @supplementary_service_order_bill.supplementary_service_order
    @supplementary_service_order_bill = current_user.has_access?(@service_order) ? @supplementary_service_order_bill : nil
  end


  def get_service_order
    @service_order = SupplementaryServiceOrder.find_by_id(params[:id])
    unless current_user.has_access?(@service_order)
      render json: {exception: {message: "Sorry, service order could not be found" } }, status: :not_found
      return
    end
  end
  def get_provided_for_url
    unless @service_provider.present?
      if @service_order&.provided_for.present?
        provided_for_url =   case
                when @service_order.provided_for.is_a?(Quote)
                  pickup_request_url(@service_order.provided_for.id)
                when @service_order.provided_for.is_a?(Lr)
                  consignment_url(@service_order.provided_for.id)
                when @service_order.provided_for.is_a?(Manifest)
                  manifest_url(@service_order.provided_for.id)
                when @service_order.provided_for.is_a?(Vehicle) 
                  if [@service_order.provided_for.owned_by_company_id,@service_order.provided_for.managed_by_company_id].include?(current_company.id)
                    vehicle_url(@service_order.provided_for.id) 
                  else
                    nil
                  end
                when @service_order.provided_for.is_a?(Challan)
                  procurement_challan_url(@service_order.provided_for.response_id, @service_order.provided_for)
                else
                  nil
                end
      end
    end
    provided_for_url
  end

end
