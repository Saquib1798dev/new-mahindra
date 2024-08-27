class LedgersController < DesktopController

  before_filter :only => [:index, :show, :new, :create, :update, :edit, :activate, :deactivate, :audits] {|c| c.authorize_filter([:manage_ledgers]) }
  before_filter :only => [:dashboard, :passbook] {|c| c.authorize_filter([:view_ledger_passbook]) }
  before_filter :can_manage_record, :only => [:show, :edit, :update, :create, :activate, :deactivate, :passbook, :audits]

  def index
    @entity_type = params[:entity_type]
    @ledgers = []
    case @entity_type
    when Ledger::ENTITY_TYPE_VENDOR
      @ledgers = current_user.vendor_wallets
    when Ledger::ENTITY_TYPE_CUSTOMER
      @ledgers = current_company.customers_ledgers
    when Ledger::ENTITY_TYPE_DRIVER
      @ledgers = current_company.drivers_ledgers
    when Ledger::ENTITY_TYPE_FACILITY
      @ledgers = current_company.facilities_ledgers
    else
      redirect_to ledgers_url(entity_type: Ledger::ENTITY_TYPE_VENDOR)
      @ledgers = []
    end
    @ledgers
  end

  def audits
    @audits =  @ledger.audits.descending.limit(15)
    render_facebox_block
  end

  def dashboard
    logger.info("action is " + action_name.to_s)
    logger.info("controller is " + controller_name.to_s)
    @entity_type = params[:entity_type]
    @ledgers = []
    case @entity_type
    when Ledger::ENTITY_TYPE_VENDOR
      @ledgers = current_user.vendor_wallets
    when Ledger::ENTITY_TYPE_CUSTOMER
      @ledgers = current_company.customers_ledgers
    when Ledger::ENTITY_TYPE_DRIVER
      @ledgers = current_company.drivers_ledgers
     when Ledger::ENTITY_TYPE_FACILITY
      @ledgers = current_company.facilities_ledgers
    else
      redirect_to dashboard_ledgers_url(entity_type: Ledger::ENTITY_TYPE_VENDOR)
      @ledgers = []
    end
    @ledgers
  end

  def passbook
    @entity_type = params[:entity_type]
    @ledger_entries = @ledger.ledger_entries
    @pending_recharges = @ledger.pending_recharges
    @chargeable = @ledger
    @payor_payment_accounts = @ledger.payor_payment_accounts(current_user)
    @payee_payment_accounts = @ledger.payee_payment_accounts(current_user)
    @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, "Both", true)
    @chargeable_charges_summary_array = @chargeable.charges_summary_array(current_company)
  end


  def show
  end

  def edit
    @entity_type = params[:entity_type]
  end

  def update
  @ledger.current_balance = 0 unless @ledger.current_balance.present?
  @ledger.current_balance = @ledger.max_balance.to_f if !@ledger.current_balance.present? && @ledger.is_credit_wallet?
  @ledger.ledger_type = params[:ledger][:ledger_type]
    if @ledger.update_attributes(params[:ledger])
      @entity_type = params[:entity_type]
      redirect_to ledgers_url(entity_type: @entity_type), notice: 'Ledger was successfully updated'
    else
      render action: "edit"
    end
  end

  def new
    @entity_type = params[:entity_type].presence || Ledger::ENTITY_TYPE_VENDOR
    prepare_new
    @ledger = Ledger.new
  end

  def create
    @entity_type = params[:entity_type]
    @ledger.ledger_type = params[:ledger][:ledger_type]
    @ledger.company = current_company
    @ledger.current_balance = 0 unless @ledger.current_balance.present?
    @ledger.current_balance = @ledger.max_balance.to_f if @ledger.is_credit_wallet?
    if @ledger.save
      redirect_to ledgers_url(entity_type: @entity_type), notice: 'Ledger was successfully created'
    else
      prepare_new
      render action: "new"
    end
  end

  def activate
    note = @ledger.activate! ? 'Ledger was successfully activated.' : 'Error activating Ledger'
    @entity_type = params[:entity_type]
    redirect_to ledgers_url(entity_type: @entity_type), notice:note
  end

  def deactivate
    note = @ledger.deactivate! ? 'Ledger was successfully deactivated.' : 'Error deactivating Ledger'
    @entity_type = params[:entity_type]
    redirect_to ledgers_url(entity_type: @entity_type), notice:note
  end

  private
  
  def prepare_new_for_vendor
    @vendors_list = []
    @facilities_list = []
    all_vendors_facilities = {}
    all_vendors_and_facilities = current_company.vendors.includes(:facilities)
    all_vendors_and_facilities.each do |v|
      vendor_facilities = {id: v.id, name: v.name, facilities: [['NONE', -1]] + v.facilities.map{ |f| [f.name, f.id ] } }
      all_vendors_facilities[v.id] = vendor_facilities
      @vendors_list.push([v.name, v.id])
    end
    @vendors_facilities_json = all_vendors_facilities.to_json
    all_vendors_facilities[@vendors_list.first[1]][:facilities].each{|f| @facilities_list.push(f)}
  end

  def prepare_new_for_driver
    @drivers_list = []
    current_company.drivers.each{ |d| @drivers_list.push(["#{d.name} (#{d.mobile_number})", d.id]) }
  end

  def prepare_new_for_customer
    @customers_list = []
    current_company.customers.select('companies.id, companies.name').each{ |c| @customers_list.push([ c.name, c.id]) }
  end

  def prepare_new_for_facility
    @facilities_list = []
    current_company.facilities.select('facilities.id, facilities.name').each{ |c| @facilities_list.push([ c.name, c.id]) }
  end


  def prepare_new
    case @entity_type
    when Ledger::ENTITY_TYPE_VENDOR
      prepare_new_for_vendor
    when Ledger::ENTITY_TYPE_CUSTOMER
      prepare_new_for_customer
    when Ledger::ENTITY_TYPE_DRIVER
      prepare_new_for_driver
    when Ledger::ENTITY_TYPE_FACILITY
      prepare_new_for_facility
    else
      prepare_new_for_vendor
      @entity_type = Ledger::ENTITY_TYPE_VENDOR
    end
  end

  def can_manage_record
    if params[:id].present?
      @ledger = Ledger.find_by_id(params[:id])
      unless @ledger.present?
        redirect_to ledgers_url, notice: "Ledger Not Found"
        return false
      end
    elsif params[:ledger].present?
      @ledger = Ledger.new(params[:ledger]) 
      unless @ledger.ledgerable_type.present?
        vendor_id = params[:vendor_id]
        facility_id = params[:facility_id]
        customer_id = params[:customer_id]
        if vendor_id.present? && facility_id == "-1" 
          @ledger.ledgerable_type = 'Company'
          @ledger.ledgerable_id = vendor_id.to_i
        elsif vendor_id.present? && facility_id != "-1"
          @ledger.ledgerable_type = 'Facility'
          @ledger.ledgerable_id = facility_id.to_i
        elsif !vendor_id.present? && facility_id.present?
          @ledger.ledgerable_type = 'Facility'
          @ledger.ledgerable_id = facility_id.to_i
        else
          logger.info("No use case")
        end
      end
    else 
      logger.info("neither id nor ledger params were found")
      redirect_to ledgers_url, notice: "Ledger Not Found"
      return false
    end
    @ledgerable = @ledger.ledgerable
    if @ledgerable.kind_of?(Company)
      unless [current_company.vendor_ids, current_company.customer_ids].flatten.include?(@ledgerable.id)
        redirect_to ledgers_url, notice: "Vendor / Customer not found"
        return false
      end
    elsif @ledgerable.kind_of?(Facility)
      if current_company.facility_ids.include?(@ledgerable.id)
        return true
      elsif !current_company.vendor_facility_list.map{|v| v[1]}.include?(@ledgerable.id)
        redirect_to ledgers_url, notice: "Facility not found"
        return false
      end
    elsif @ledgerable.kind_of?(Driver)
      unless current_company.driver_ids.include?(@ledgerable.id)
        redirect_to ledgers_url, notice: "Driver Not Found"
        return false
      end
    else  
      logger.info("#{@ledger.ledgerable_type} not supported for Ledgers yet")
      redirect_to ledgers_url, notice: "#{@ledger.ledgerable_type} not supported for ledgers yet"
    end
  end

end

