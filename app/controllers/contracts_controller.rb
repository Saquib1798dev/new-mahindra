# == Schema Information
#
# Table name: contracts
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  start_date                                     :date
#  end_date                                       :date
#  provided_service_option_id                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  vendor_id                                      :integer
#  customer_id                                    :integer
#  creator_company_id                             :integer
#  gc_or_lr_charge                                :decimal(12, 3)
#  notes                                          :text
#  credit_days                                    :integer
#  is_shipper_risk                                :boolean          default(FALSE)
#  is_cost_plus_model                             :boolean          default(FALSE)
#  is_payment_passing_through                     :boolean
#  request_id                                     :integer
#  weight_per_cft                                 :decimal(12, 3)
#  cost_plus_percentage                           :decimal(12, 3)   default(0.0)
#  when_to_invoice                                :string(255)      default("delivered_with_pod")
#  invoice_group                                  :string(255)      default("")
#  billing_cycle_period                           :string(255)      default("monthly")
#  billing_cycle_number_of_invoices_in_the_period :integer          default(1)
#  billing_cycle_starting_day                     :integer          default(1)
#  billing_cycle_starting_date                    :integer          default(1)
#  defined_by                                     :string(255)      default("truck")
#  is_defined_by_consignment                      :boolean
#  set_by_fuel                                    :boolean          default(FALSE)
#  base_fuel_price                                :decimal(12, 3)
#  upper_rate_revision_point                      :decimal(12, 3)
#  lower_rate_revision_point                      :decimal(12, 3)
#  upper_rate_revision_val                        :decimal(12, 3)
#  lower_rate_revision_val                        :decimal(12, 3)
#  revision_unit                                  :string(255)
#  fuel_location_id                               :integer
#  invoice_from_id                                :integer
#  invoice_to_id                                  :integer
#  creator_id                                     :integer
#  updater_id                                     :integer
#  trip_level_charge_required                     :boolean          default(FALSE)
#  invoice_print_group                            :string(255)      default("")
#  cost_center                                    :string(255)
#  profit_center                                  :string(255)
#  business_area                                  :string(255)
#  is_taxable                                     :boolean
#
# Indexes
#
#  idx_contracts_on_customer_vendor_provided_service_op  (customer_id,vendor_id,provided_service_option_id)
#  index_contracts_on_request_id                         (request_id)
#

class ContractsController < DesktopController
  before_action :service_provider_login_required
  #before_action :check_for_inherited_contract, :only =>[:edit_rates]
  before_action :get_current_company
  before_action :only => [:show, :index, :new, :create ] {|c| c.authorize_filter([:view_customer_contract, :view_vendor_contract,:edit_customer_contract, :edit_vendor_contract]) }
  before_action :only => [:update, :edit, :destroy, :edit_rates] {|c| c.authorize_filter(check_privilege) }
  before_action :only => [:manage_contracts, :fetch_contracts] {|c| c.authorize_filter([:view_manage_contract]) }
  before_action :set_contract_type, :except => [:auto_complete_for_contract_customer_name, :auto_complete_for_contract_vendor_name, :manage_contracts, :fetch_contracts]
  before_action :get_contract, :except => [:index, :new, :create, :auto_complete_for_contract_customer_name, :auto_complete_for_contract_vendor_name, :search, :inheritable_contracts_list, :fetch_live_details, :manage_contracts, :fetch_contracts, :fetch_shippers_and_data, :save_draft, :fetch_saved_data]
  before_action :set_menu_to_settings, :except => [:auto_complete_for_contract_customer_name, :auto_complete_for_contract_vendor_name, :search]
  before_action :set_second_level_menu_to_service_provider, :except => [:auto_complete_for_contract_customer_name, :auto_complete_for_contract_vendor_name, :search] # this uses vendor flag
  before_action :check_if_customer_contract, :only => [:new_customer_lane, :create_customer_lane, :customer_lanes, :destroy_customer_lane, :edit_minimum_charges]
  before_action :get_contract_rate_info , :only => [:show_rates, :edit_rates ]
  before_action :set_and_get_request , :only => [:edit, :update , :create ]

  def index
    @contracts = @current_company.active_contracts(@contract_type, params[:page])
    if current_user&.company_classification_tags.present?
      @contracts = @contracts.joins(customer: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}) if @contract_type == CUSTOMER
      @contracts = @contracts.joins(vendor: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}) if @contract_type == VENDOR
    end
    render_facebox_block
  end

  def show
    render_facebox_block
    #redirect_to :action => "edit", :type => @contract_type
  end

  def new
    @contract = @current_company.build_contract(@contract_type)
    @contract_distances = ContractDistance::CONTRACT_DISTANCE_LIST.map{|cd| @contract.contract_distances.build(name: cd)}
    get_provided_service_options
    get_additional_details
    render_facebox_block
  end

  def edit
    if @contract.editable?(@current_company.id)
      _contract_distances = ContractDistance::CONTRACT_DISTANCE_LIST.map{|cd| _cd = @contract.contract_distances.where(name: cd); 
                                                                      _cd.presence || @contract.contract_distances.build(name: cd) }.compact.flatten
      @contract_distances = sort_contract_distances_by_sequence(_contract_distances)
      @is_edit_action = true
      get_provided_service_options
      get_additional_details
    else
      flash[:error] = "You don't have permission to edit this."
      redirect_to contracts_path(:type => @contract_type)
    end
  end

  def create
    if params[:company_group].present?
      if session[:draft_data].blank?
        flash[:alert] = "Please select data in the modal before proceeding."
        redirect_to new_contract_path(type: @contract_type) and return
      end
    end
     # Retrieve stored draft data if available
    selected_data = session[:draft_data]

    params[:contract][:original_shipper_group_id] = nil if params[:original_shipper].present?
    params[:contract][:original_shipper_id] = nil if params[:company_group].present?
    
    if params[:contract]["inherited_from_contract_id"].present?
      @inherited_contract = Contract.find params[:contract]["inherited_from_contract_id"]
      params[:contract][:is_cost_plus_model] = @inherited_contract.is_cost_plus_model
      params[:contract][:cost_plus_percentage] = @inherited_contract.cost_plus_percentage
    end

    params[:contract][:group_data] = selected_data.to_json if selected_data.present?
    session[:draft_data] = nil
    @contract = Contract.new(params[:contract])
    if @contract.save
      flash[:notice] = 'Contract was created successfully.'
      redirect_to contracts_path(:type => @contract_type)
    else
      get_additional_details
      if params[:type] == "vendor" && @contract.vendor.present?
       @provided_service_options = @contract.vendor.all_provided_service_options_for.map { |pso| [pso.name, "#{pso.id}|#{pso.service_category_type}|#{pso.is_full_load_service?}"] }
      else
        get_provided_service_options
      end
      render :action => 'new', :type => @contract_type
    end
  end

  def update
    # Use draft data if available
    selected_data = session[:draft_data].present? ? session[:draft_data] : @contract.group_data

    # Convert to JSON only if selected_data is from session (since @contract.group_data is already JSON)
    params[:contract][:group_data] = selected_data.is_a?(String) ? selected_data : selected_data.to_json
    params[:contract][:original_shipper_group_id] = nil if params[:original_shipper].present?
    params[:contract][:original_shipper_id] = nil if params[:company_group].present?
    contract_params_with_company_group = params[:contract].merge(company_group: params[:company_group], billing_logic_type: params[:contract][:billing_logic_type])
    if @contract.editable?(@current_company.id)
      if @contract.update_attributes(contract_params_with_company_group)
        @contract&.inherited_contracts&.update_all(end_date: @contract.end_date,is_cost_plus_model: @contract.is_cost_plus_model,cost_plus_percentage: @contract.cost_plus_percentage)
        session[:draft_data] = nil
        flash[:notice] = 'Contract was successfully updated.'
        redirect_to contracts_path(:type => @contract_type)
      else
        _contract_distances = ContractDistance::CONTRACT_DISTANCE_LIST.map{|cd| _cd = @contract.contract_distances.where(name: cd); 
                                                                        _cd.presence || @contract.contract_distances.build(name: cd) }.compact.flatten
        @contract_distances = sort_contract_distances_by_sequence(_contract_distances)
        get_additional_details
        get_provided_service_options
        render :action => 'edit', :type => @contract_type
      end
    else
      flash[:error] = "You don't have permission to edit this."
      redirect_to contracts_path(:type => @contract_type)
    end
  end

  def destroy
    if @contract.editable?(@current_company.id)
      @contract.destroy
    else
      flash[:error] = "You don't have permission to delete this."
    end
    redirect_to contracts_path(:type => @contract_type)
  end

  def search
    @search_result = true
    @display_query = params[:q].gsub(/[\t\n]/, '').strip
    if @display_query.present? && @display_query.length > 3
      query = case @contract_type
              when VENDOR
                query = Contract.where(customer_id: current_company.try(:id)).where('status != ?', Contract::CLOSED).eager_load(:vendor)
              when CUSTOMER
                query = Contract.where(vendor_id: current_company.try(:id)).where('status != ?', Contract::CLOSED).eager_load(:customer)
              else
                query = Contract.where(vendor_id: current_company.try(:id), customer_id: nil).where('status != ?', Contract::CLOSED).eager_load(:vendor)
              end
      query = query.where("contracts.name like ? OR companies.name like ?", "%#{@display_query}%", "%#{@display_query}%")
      contracts = query.limit(DEFAULT_SEARCH_PAGE_SIZE)
      if contracts.blank?
        query = "("
        query += @contract_type == VENDOR ? "customer:" : "service_provider:"
        query += "#{current_company.id})"
        query += " AND (#{@display_query})"
        search = ActsAsXapian::Search.new([Contract], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        contracts = search.results.collect { |result| result[:model] }.compact
      end
      if current_user&.company_classification_tags.present?
        contracts = Contract.where(id: contracts) if contracts.is_a?(Array)
        contracts = contracts.joins(customer: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}) if @contract_type == CUSTOMER
        contracts = contracts.joins(vendor: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}) if @contract_type == VENDOR
      end
      contracts = Contract.where(id: contracts) unless (contracts.is_a?(Array) || contracts.is_a?(Contract::ActiveRecord_Relation) )
      @contracts = contracts.to_a.flatten.compact.paginate(per_page: DEFAULT_SEARCH_PAGE_SIZE)
    else
      @contracts = [].paginate(per_page: DEFAULT_SEARCH_PAGE_SIZE)
    end
    render :action => 'index', :type => @contract_type
  end

  def search_rating_rule
    @search_result = true
    @display_query = params[:q]
    if @display_query.present? && @display_query.length > 3
        rating_rules = RatingRule.eager_load([:lane]).where(contract_id: params[:id]).where(charge_type: RatingRule::FREIGHT_CHARGE).where("coordinate_pairs.name like ?", "%#{@display_query}%").limit(DEFAULT_SEARCH_PAGE_SIZE)
        if rating_rules.blank?
          begin
            query = "(reference1:"
            query += "#{params[:id]})"
            query = query +" AND (#{@display_query})"
            search = ActsAsXapian::Search.new([RatingRule], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
            rating_rules = search.results.collect { |result| result[:model] }.compact.presence
            rating_rules = RatingRule.where(charge_type: RatingRule::FREIGHT_CHARGE).where(id: rating_rules.to_a.compact.flatten.map(&:id))
          rescue RuntimeError => e
            if e.message.include?("Xapian database not opened")
              # Log the error and return an empty array
              logger.error("Xapian index not available: #{e.message}")
              rating_rules = []
            end
          end
        end
    else
        rating_rules =[]
    end
    @rating_rules = rating_rules.present? ? rating_rules.to_a.flatten.compact.paginate(page: params[:page], per_page: DEFAULT_SEARCH_PAGE_SIZE) : [].paginate
    @additional_rating_rules = @contract.additional_rating_rules
    @audits = @contract.own_and_associated_audits.limit(10)
    @is_edit_rates_action = true
    render :action => 'edit_rates', :type => @contract_type
  end
  
  def show_rates
  end
  # same info for show_rates & edit_rates -> protected method get_contract_rate_info
  def edit_rates
  end

  def contract_audits
    @rating_rule = RatingRule.find_by_id(params[:rating_rule]) if params[:rating_rule].present?
    if @rating_rule.present?
      @audits = @rating_rule.audits.order("id desc").paginate :page => params[:page], :per_page => 30
    else
      @audits = @contract.own_and_associated_audits.paginate :page => params[:page], :per_page => 30
    end
  end

  def update_rates
    if @contract.editable?(@current_company.id) || @contract.mediator_ids.include?(@current_company.id)
      if @contract.update_attributes(params[:contract])
        flash[:notice] = 'Rates were successfully updated.'
        redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
      else
        render :action => 'edit_rates', :type => @contract_type
      end
    else
      flash[:error] = "You don't have the permission to edit rates."
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    end
  end

    def inheritable_contracts_list
      current_contract = Contract.find params[:current_contract_id] if params[:current_contract_id].present?
      contract_list = current_company.inheritable_contract_list(nil,params)
      render :json=> { data: contract_list, currently_inheritate_from_contract: current_contract.present? ? current_contract.inherited_from_contract : {} }
    end

   def get_all_events
    @events = Hold.all_events(@contract, current_user)
    respond_to do |format|
      format.js
    end
   end

  def new_fuel_charge
    render_facebox_block
  end

  def create_fuel_charge
    @contract.auto_revise_validation = true
    if @contract.set_fuel_charges(params[:contract])
      flash[:notice] = 'Fuel charges were successfully updated.'
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    else
      render :action =>  'new_fuel_charge'
    end
  end

  def dph_recompute_form
    render_facebox_block
  end

  def dph_recompute
    if @contract.dph_recompute(params[:from_date], params[:to_date], params[:delete_old_revisions].to_s.downcase == "true" || false)
       flash[:success] = 'Successfully Requested for DPH Re-Revision.'
    else
       flash[:error] = @contract.errors.present? ? @contract.errors.full_messages.join(",") : "Failed to Request for DPH Re-Revision"
    end

    redirect_to edit_rates_contract_path(@contract, :type => @contract_type) and return
  end

  def new_code_for_fuel_location
    @category_code = CategoryCode.new
    render_facebox_block
  end

  def create_code_for_fuel_location
    respond_to do |format|
      @existing_cc = CategoryCode.where(params[:category_code], company_id: [Company.find_by_id(@current_company.id).try(:shipx_customer).try(:id), nil, ""])
      @category_code = CategoryCode.new(params[:category_code])
      @category_code.company_id = @current_company.id
      if @existing_cc.blank? && @category_code.save
        flash[:notice] = "Successfully created category code."
      else
        flash[:notice] = "Location already present / invalid entry."
      end
      format.html { redirect_to action: :new_fuel_charge }
    end
  end


  def new_customer_lane
    @lane = @contract.build_customer_lane
    render_facebox_block
  end

  def create_customer_lane
    lane_attr = params[:lane]
    lane_attr[:is_service_lane] = false
    lane_attr[:is_operation_lane] = false
    if @contract.editable?(@current_company.id)
      @lane = @contract.customer_lanes.new(lane_attr)
      if @lane.save
        flash[:notice] = "Successfully created customer contract lane."
        redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
      else
        render :action => 'new_customer_lane', :type => @contract_type
      end
    else
      flash[:error] = "You don't have the permission to create this lane."
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    end
  end

  def customer_lanes
    @lanes = @contract.customer_lanes
    render_facebox_block
  end

  def destroy_customer_lane
    if @contract.editable?(@current_company.id)
      @lane = @contract.customer_lanes.find(params[:customer_lane_id])
      @lane.destroy
      flash[:notice] = "Successfully destroyed customer contract lane."
    else
      flash[:error] = "You don't have the permission to delete this lane."
    end
    redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
  end

  def edit_minimum_charges
    @invoice_minimum_charges = @contract.invoice_minimum_charges.sort_by(&:vendor_facility_id)
    render_facebox_block
  end

  def close_form
    render_facebox_block
  end

  def close
    if @contract.editable?(@current_company.id)
      if @contract.update_attributes(params[:contract])
        _desc = "Cancelled from #{@contract.end_date}"
        _desc += " (#{params[:event][:notes]})" if params[:event].present? && params[:event][:notes].present?
        @contract.create_general_event({description: _desc}, current_user)
        flash[:notice] = "Successfully Cancelled Contract."
      else
        flash[:error] = "Unable to Cancelled Contract."
      end
    else
      flash[:error] = "You don't have the permission to delete this lane."
    end
    redirect_to contracts_path(:type => @contract_type)
  end

  def suspend_form
    render_facebox_block
  end

  def suspend
    if @contract.editable?(@current_company.id)
      if @contract.update_attributes(params[:contract])
        _desc = "Suspended from #{@contract.suspended_at}"
        _desc += " (#{params[:event][:notes]})" if params[:event].present? && params[:event][:notes].present?
        @contract.create_general_event({description: _desc}, current_user)
        flash[:notice] = "Successfully Suspended Contract."
      else
        flash[:error] = "Unable to Suspended Contract."
      end
    else
      flash[:error] = "You don't have the permission to delete this lane."
    end
    redirect_to contracts_path(:type => @contract_type)
  end

  def activate_form
    render_facebox_block
  end

  def activate
    if @contract.editable?(@current_company.id)
      suspended_at = @contract.suspended_at
      if @contract.update_attributes({status: Contract::CREATED, suspended_at: nil})
        _desc = "Un-suspended which is suspended on #{TranstechHelper.notify_date_without_time(suspended_at)}"
        _desc += " (#{params[:event][:notes]})" if params[:event].present? && params[:event][:notes].present?
        @contract.create_general_event({description: _desc}, current_user)
        flash[:notice] = "Successfully Activated Contract."
      else
        flash[:error] = "Unable to Activate Contract."
      end
    else
      flash[:error] = "You don't have the permission to delete this lane."
    end
    redirect_to contract_path(@contract, :type => @contract_type)
  end

  def configure_distance
    get_and_sort_contract_distance
    render_facebox_block
  end

  def update_configuration
    attrs = remove_unchecked_contract_distances(params[:contract])
    flag = @contract.update_attributes(attrs)
    if flag
      flash[:notice] = "Configuration success"
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    else
      get_and_sort_contract_distance
      flash[:error]  = "Configuration Failure"
      render 'configure_distance'
    end
  end

  def fetch_live_details
    @contract = Contract.new(vendor_id: params[:vendor_id], customer_id: params[:customer_id])
    get_additional_details
    @internal_orders = @internal_orders.map{|_io| {id: _io.id, number: _io.number, cost_center: _io.cost_center, profit_center: _io.profit_center, business_area: _io.business_area, invoice_facility_id: _io.invoice_facility_id}}.unshift({id: nil, number: "Select"})
    respond_to do |format|
      format.html
      format.json {render :json=> { internal_order: @internal_order, internal_orders: @internal_orders, references: @references.map{|_io| {id: _io, name: _io}}.unshift({id: nil, name: "Select"})} }
    end
  end

  def manage_contracts
    render layout: "application_react"
  end

  def fetch_contracts
    @contract_type = params[:type]
    contracts = @current_company.contracts_by(@contract_type)
    if params[:status] == "active"
      contracts = contracts.where('status = ? AND end_date >= ?',Contract::CREATED, Date.today).order('id desc')
    elsif params[:status] == "suspended"
      contracts = contracts.where('status = ?', Contract::SUSPENDED).order('id desc')
    elsif params[:status] == "closed"
      contracts = contracts.where('status = ? ', Contract::CLOSED).order('id desc')
    else
      contracts = contracts.where('status = ? AND  end_date < ?',Contract::CREATED, Date.today).order('id desc')
    end
    contracts = contracts.where(customer_id: params[:company_id]) if @contract_type == CUSTOMER && !params[:company_id].to_i.zero?
    contracts = contracts.where(vendor_id: params[:company_id]) if @contract_type == VENDOR && !params[:company_id].to_i.zero?
    contracts = contracts.where(original_shipper_id: params[:customer_id]) if @contract_type == VENDOR && !params[:customer_id].to_i.zero?
    contracts = contracts.where(provided_service_option_id: params[:provided_service_option_id]) unless params[:provided_service_option_id].to_i.zero?
    contracts = contracts.where(name: params[:name]) unless params[:name].blank? || params[:name] == 'null'
    contracts = contracts.limit(params[:limit].presence || 50)
    @data_list = []
    _preload_array = [:holds, :customer, :vendor, :original_customer, :invoice_from, :invoice_to, :internal_order, :provided_service_option]
    contracts.preload(_preload_array).each do |contract|
        data = {}
        data[:id] = contract.id
        data[:contract_type] = @contract_type
        data[:hold_status] = contract.holds.map { |h| [h.hold_type&.hold_type, h.remarks].reject(&:blank?).join(" => ")}.join("<br/>")
        data[:company_id] = params[:type] == CUSTOMER ? contract.customer.try(:id) : (@contract_type == VENDOR  || @contract_type == MEDIATOR ? contract.vendor.try(:id) : '')
        data[:company_name] = params[:type] == CUSTOMER ? contract.customer.try(:name) : 
                              (@contract_type == VENDOR  || @contract_type == MEDIATOR ? contract.vendor.try(:name) : '')
        data[:name] = contract.try(:name)
        data[:start_date] = contract.try(:start_date)
        data[:end_date] = contract.try(:end_date)
        data[:customer_id] = contract.try(:original_customer).try(:id).presence || ''
        data[:customer] = contract.try(:original_customer).try(:name).presence || ''
        data[:internal_order_number] = contract.try(:internal_order).try(:number).presence || ''
        data[:invoice_from] = contract.try(:invoice_from).try(:code).presence || ''
        data[:invoice_to] = contract.try(:invoice_to).try(:code).presence || ''
        data[:provided_service_option_id] = contract.try(:provided_service_option).try(:id).presence || ''
        data[:service] = contract.try(:provided_service_option).try(:name).presence || ''
        data[:payment_mode] = contract.try(:payment_mode).try(:humanize)
        data[:priority] = contract.priority
        data[:category] =  contract.category
        data[:freight_from] = !contract.defined_by_supplementary_service? ? contract.inherited_from_contract.try(:name).presence || '' : ''
        @data_list << data
    end
    respond_to do |format|
      format.json {render json: {contracts: @data_list}, status: 200 }
    end
  end

  def save_draft
    # Reset session[:draft_data] before storing new values
    session[:draft_data] = nil

    if params["selected_data"].present? && params["selected_data"].values.any?(&:present?)
      session[:draft_data] = params["selected_data"]
    end

    render json: { success: true, draft_data: session[:draft_data] }
  end

  def fetch_shippers_and_data
    group_id = params[:group_id]
    shippers = CompanyGroup.find(params['group_id']).companies
    # shippers = Company.where(id: '123052')
    # internal_orders = shippers.flat_map(&:customer_internal_orders)
    internal_orders = current_company.customer_internal_orders
    invoice_to = shippers.flat_map do |company|
      company.facilities.select(&:is_invoice_facility?).map do |facility|
        {
          name: "#{facility.name}(#{facility.code})--#{facility.gst_no}",
          id: facility.id
        }
      end
    end

    invoice_from = current_company.facility_list_with_code_and_gst_no.map do |facility|
      {
        name: "#{facility[0]}(#{facility[1]})", # Assuming facility[0] is name & facility[1] is id
        id: facility[1]
      }
    end

  # Map internal orders to their respective shippers
  @internal_orders = shippers.map do |shipper|
    {
      id: shipper.id,
      name: shipper.name,
      internal_orders: internal_orders.where(customer_id: shipper.id).map do |io|
        {
          id: io.id,
          number: io.number,
          cost_center: io.cost_center,
          profit_center: io.profit_center,
          business_area: io.business_area,
          invoice_facility_id: io.invoice_facility_id
        }
      end
    }
  end
  render json: {
    shippers: shippers.as_json(only: [:id, :name]),
    internal_orders: @internal_orders,
    invoice_from: invoice_from,
    invoice_to: invoice_to
  }
  end

  def fetch_saved_data
    begin
      contract = Contract.find(params[:id])

      unless contract&.group_data.blank? || contract.group_data == "null"
        parsed_data = JSON.parse(contract.group_data)
        # Fetch shippers and associated data based on group ID
        group_id = params[:group_id]
        shippers = CompanyGroup.find(group_id).companies
        # shippers = Company.where(id: '123052')
        internal_orders = current_company.customer_internal_orders
        facilities = shippers.flat_map { |company| company.facilities.select(&:is_invoice_facility?) }

        # Prepare invoice_from and invoice_to data
        invoice_data = facilities.map do |facility|
          {
            id: facility.id,
            name: "#{facility.name}(#{facility.code})--#{facility.gst_no}"
          }
        end

        invoice_from = current_company.facility_list_with_code_and_gst_no.map do |facility|
          {
            name: "#{facility[0]}(#{facility[1]})", # Assuming facility[0] is name & facility[1] is id
            id: facility[1]
          }
        end
        # # Prepare internal orders data
        # internal_orders_data = internal_orders.map do |io|
        #   {
        #     id: io.id,
        #     number: io.number,
        #     cost_center: io.cost_center,
        #     profit_center: io.profit_center,
        #     business_area: io.business_area,
        #     invoice_facility_id: io.invoice_facility_id
        #   }
        # end

        # Map internal orders to their respective shippers
        @internal_orders = shippers.map do |shipper|
          {
            id: shipper.id,
            name: shipper.name,
            internal_orders: internal_orders.where(customer_id: shipper.id).map do |io|
              {
                id: io.id,
                number: io.number,
                cost_center: io.cost_center,
                profit_center: io.profit_center,
                business_area: io.business_area,
                invoice_facility_id: io.invoice_facility_id
              }
            end
          }
        end

        # Construct response data by merging parsed_data with additional information
        response_data = parsed_data.values.map do |item|

          facility_to = facilities.find { |f| f.id == item["invoiceOrderTo"].to_i }
          facility_from = facilities.find { |f| f.id == item["invoiceOrderFrom"].to_i }
          shipper = Company.find(item["rowId"].gsub('row-', '').to_i)

          {
            rowId: item["rowId"],
            costCenter: item["costCenter"],
            profitCenter: item["profitCenter"],
            internalOrder: item["internalOrder"],
            invoiceOrderTo: item["invoiceOrderTo"],
            invoiceOrderFrom: item["invoiceOrderFrom"],

            # Shippers data
            shippers: shippers.map { |s| { id: s.id, name: s.name, selected: s.id == shipper&.id } },

            # Internal Orders data
            # internalOrders: @internal_orders.map do |io|
            #   {
            #     id: io[:id],
            #     number: io[:number],
            #     cost_center: io[:cost_center],
            #     profit_center: io[:profit_center],
            #     business_area: io[:business_area],
            #     invoice_facility_id: io[:invoice_facility_id],
            #     selected: io.[:id].to_s == item["internalOrder"]
            #   }
            # end,

            internalOrders: @internal_orders.flat_map do |shipper|
              shipper[:internal_orders].map do |io|
                {
                  id: io[:id],
                  number: io[:number],
                  cost_center: io[:cost_center],
                  profit_center: io[:profit_center],
                  business_area: io[:business_area],
                  invoice_facility_id: io[:invoice_facility_id],
                  selected: io[:id].to_s == item["internalOrder"]
                }
              end
            end,
            # Invoice From data
            invoiceFrom: invoice_from.map { |f| { id: f[:id], name: f[:name], selected: f[:id].to_s == item["invoiceOrderFrom"] } },

            # Invoice To data
            invoiceTo: invoice_data.map { |f| { id: f[:id], name: f[:name], selected: f[:id].to_s == item["invoiceOrderTo"] } },

            # Profit Center data
            profitCenters: @internal_orders.map do |io|
              { 
                id: io[:id], 
                name: io[:profit_center], 
                selected: io[:id].to_s == item["profitCenter"] 
              }
            end
          }
        end

        # Send only the response_data
        render json: response_data
      else
        render json: { error:  "Group Data not Present" }, status: :unprocessable_entity
      end
    rescue => e
      render json: { error: "An error occurred: #{e.message}" }, status: :internal_server_error
    end
  end

  protected

  def get_and_sort_contract_distance
    _contract_distances = ContractDistance::CONTRACT_DISTANCE_LIST.map{|_cd| cont_dist = @contract.contract_distances.where(name: _cd);
                                                                      cont_dist.presence || @contract.contract_distances.build(name: _cd) }.compact.flatten
    @contract_distances = sort_contract_distances_by_sequence(_contract_distances)
  end

  def sort_contract_distances_by_sequence(_contract_distances)
    @contract_distances = _contract_distances.select(&:sequence).sort_by{|c| c.sequence}
    @contract_distances << _contract_distances.select{|cd| cd.id.nil? }
    @contract_distances.compact.flatten
  end

  # def remove_unchecked_contract_distances(attrs)
  #   attrs[:contract_distances_attributes].each do |a|
  #     attrs[:contract_distances_attributes].delete(a.first) if a.last[:is_checked] == '0'
  #     delete_checked_contract_distance(a.last[:id]) if a.last[:is_checked] == '0' && a.last[:id].present? 
  #   end
  #   return attrs
  # end

  def remove_unchecked_contract_distances(attrs)
    attrs = attrs.with_indifferent_access
    attrs[:contract_distances_attributes].each do |a|
      dist = a.last.with_indifferent_access
      attrs[:contract_distances_attributes].delete(a.first) if dist[:is_checked] == '0'
      delete_checked_contract_distance(dist[:id]) if dist[:is_checked] == '0' && dist[:id].present? 
    end
    return attrs
  end

  def delete_checked_contract_distance(cd_id)
    @contract.contract_distances.destroy(cd_id)
  end

  def get_current_company
    @current_company = current_user.employed_by
  end

#  def check_for_inherited_contract
#     contract = Contract.find_by_id params[:id]
#    if contract.try(:inherited_from_contract_id).present?
#        flash[:error] = "Rating Rules cannot be added for this contract."
#        redirect_to_referer_or_default dashboard_path
#    end
#  end

  def set_contract_type
    if params[:type].present? && params[:type] == VENDOR
      @contract_type = VENDOR
    elsif params[:type].present? && params[:type] == CUSTOMER
      @contract_type = CUSTOMER
    elsif  params[:type].present? && params[:type] == MEDIATOR
      @contract_type = MEDIATOR
    else
      @contract_type = GENERAL_CONTRACT
    end
  end

  def vendor_contract?
    @contract_type == VENDOR
  end

  def get_contract
    @contract = @current_company.find_contract(params[:id].try(:to_i), @contract_type)
    if @contract.blank?
      flash[:notice] = 'No such contract found.'
      redirect_to contracts_path, :type => @contract_type
    end
  end

  def get_additional_details
    companies = [@current_company.id]
    companies = companies + [@contract.vendor.id] if @contract.vendor.present?
    companies = companies + [@contract.customer.id] if @contract.customer.present?
    @references = CustomTemplate.references(companies, 'print', 'invoice_print')
    @internal_orders = vendor_contract? ? [] : @contract.vendor.try(:find_valid_customer_internal_order, {customer_id: @contract.customer_id})
  end

  def get_provided_service_options
    @provided_service_options = @current_company.all_provided_service_options_for.map { |pso| [pso.name, "#{pso.id}|#{pso.service_category_type}|#{pso.is_full_load_service?}"] }
  end

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link = "service_provider"
  end


  def check_if_customer_contract
    unless @contract_type == CUSTOMER
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    end
  end

  def get_contract_rate_info
    @audits = @contract.own_and_associated_audits.limit(10)
    @rating_rules = @contract.display_rating_rules(params[:freight_charge_page])
    @additional_rating_rules = @contract.additional_rating_rules(params[:additional_charge_page])
    @is_edit_rates_action = true
  end

  def set_and_get_request
    $request = request["type"]  if request["type"].present?
    puts "set_and_get_request method: #{$request}"
    logger.info("set_and_get_request method: #{$request}")
  end

  def check_privilege
    privilege = case params[:type]
                  when VENDOR then [:edit_vendor_contract]
                  else [:edit_customer_contract]
                end
    privilege
  end
end
