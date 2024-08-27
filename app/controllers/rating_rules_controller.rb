# == Schema Information
#
# Table name: rating_rules
#
#  id                                      :integer          not null, primary key
#  lane_service_id                         :integer
#  contract_id                             :integer
#  min_charges                             :decimal(12, 3)
#  fixed_charges_per_unit                  :decimal(12, 3)
#  forward_transportation_charges_per_unit :decimal(12, 3)
#  unit                                    :string(255)
#  rating_rule_logic                       :text
#  created_at                              :datetime
#  updated_at                              :datetime
#  is_for_full_load                        :boolean          default(FALSE)
#  serviced_truck_category_id              :integer
#  lower_unit_limit                        :decimal(12, 3)
#  higher_unit_limit                       :decimal(12, 3)
#  detention_charges                       :decimal(12, 3)
#  number_of_free_detention_days           :integer
#  facility_category_id                    :integer
#  charge_type                             :string(30)
#  response_id                             :integer
#  product_category_id                     :integer
#  start_date                              :date
#  end_date                                :date
#  revised                                 :boolean          default(FALSE)
#  fixed_charges                           :decimal(12, 3)
#
# Indexes
#
#  index_rating_rules_on_charge_type      (charge_type)
#  index_rating_rules_on_contract_id      (contract_id)
#  index_rating_rules_on_lane_service_id  (lane_service_id)
#

class RatingRulesController < DesktopController
  before_action :service_provider_login_required
  before_action :set_contract_type
  before_action :get_current_company_and_contract
  before_action :service_items
  before_action :set_second_level_menu_to_service_provider
  before_action :only => [:create, :destroy, :edit, :new, :update_rating_rule]  {|c| c.authorize_filter(nil, skip_check=true)} #Log the entry & skip_check
  
  def get_charge_type
    render_facebox_block
  end

  def new
    set_charge_type
    is_for_full_load = @contract.is_for_full_load?
    @rating_rule = @contract.rating_rules.new(:charge_type => @charge_type, 
                                              :is_for_full_load => is_for_full_load )
    render_facebox_block
  end

  def refresh_form
    set_charge_type
    is_for_full_load = @contract.is_for_full_load?
    @rating_rule = @contract.rating_rules.new(:charge_type => @charge_type, 
                                              :is_for_full_load => is_for_full_load )
  end

  def create
    #@rating_rule = @contract.rating_rules.new(params[:rating_rule])
    @rating_rule = RatingRule.new(params[:rating_rule])
    @rating_rule.contract_id = @contract.id
    @rating_rule.update_attributes(:start_date => @contract.start_date, :end_date => @contract.end_date)
    if @rating_rule.save
      flash[:notice] = 'Rate was added successfully.'
      redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
    else
      @defined_by_consignment = @rating_rule.defined_by_consignment?
      render :action => 'new'
    end
  end

  def edit
    set_charge_type
    is_for_full_load = @contract.is_for_full_load?
    @rating_rule = @contract.rating_rules.where(id: params[:id]).try(:first)
    render_facebox_block
  end

  def destroy
    @rating_rule = @contract.rating_rules.find(params[:id])
    deletable_rrs = fetch_deletable_rating_rules(@contract, @rating_rule)
    if deletable_rrs.flatten.uniq.compact.map(&:destroy)
      flash[:notice] = "Successfully deleted rate."
    else
      flash[:notice] = "Sorry, could not delete rate."
    end
    redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
  end

  def update_rating_rule
    @rating_rule = @contract.rating_rules.find(params[:rating_rule][:id])
    if @contract.editable?(@current_company.id) || @contract.mediator_ids.include?(@current_company.id)
        params[:rating_rule][:max_charges] = params[:rating_rule][:max_charges].to_f.round(2)
      if @rating_rule.update_attributes(params[:rating_rule])
        flash[:notice] = 'Rates were successfully updated.'
      else
        flash[:error] = (["Rate update failed"] + @rating_rule.errors.full_messages).safe_join_for_html('<br/>')
      end
    else
      flash[:error] = "You don't have the permission to edit rates."
    end
    redirect_to edit_rates_contract_path(@contract, :type => @contract_type)    
  end

  def revise_rate
    @rating_rule = @contract.rating_rules.where(id: params[:id]).try(:first)
    render_facebox_block
  end

  def create_or_revise_rates
    @rr = @contract.rating_rules.find(params[:rating_rule][:id])
    if (params[:rating_rule][:start_date].to_date < @contract.start_date || params[:rating_rule][:start_date].to_date > @contract.end_date)
      flash[:error] = "Effective dates should be between the contract effective dates"
    elsif @rr.present? && @rr.revised == false && (@rr.min_charges.to_f != params[:rating_rule][:min_charges].to_f || @rr.forward_transportation_charges_per_unit.to_f != params[:rating_rule][:forward_transportation_charges_per_unit].to_f || @rr.start_date != params[:rating_rule][:start_date].to_date || @rr.fixed_charges_per_unit.to_f != params[:rating_rule][:fixed_charges_per_unit])
      flag = RatingRule.shipx_transaction { @rr.revise_and_create_rating_rule(params[:rating_rule]) }
      flash[:error] = "Rate revision for the rating rule failed" unless flag
    else
      flash[:error] = "Rate revision for the rating rule failed"
    end
    redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
  end

  def related_rules
    @rr = @contract.rating_rules.where(id: params[:id]).try(:first)
    @rating_rules = @contract.rating_rules.where(lane_service_id: @rr.lane_service_id, product_category_id: @rr.product_category_id, serviced_truck_category_id: @rr.serviced_truck_category_id, charge_type: @rr.charge_type, facility_category_id: @rr.facility_category_id, facility_id: @rr.facility_id, service_item_id: @rr.service_item_id, unit: @rr.unit)
    render_facebox_block
  end

  def get_all_related_rules
    @rr = @contract.rating_rules.where(id: params[:id]).try(:first)
    @rating_rules = @contract.rating_rules.where(lane_service_id: @rr.lane_service_id, product_category_id: @rr.product_category_id, serviced_truck_category_id: @rr.serviced_truck_category_id, charge_type: @rr.charge_type, facility_category_id: @rr.facility_category_id, facility_id: @rr.facility_id, service_item_id: @rr.service_item_id, unit: @rr.unit)
    render_facebox_block
  end
  
  private

  def fetch_deletable_rating_rules(contract, rr)
    if Date.today >= rr.start_date && Date.today <= rr.end_date
      rrs = contract.rating_rules.where(lane_service_id: rr.lane_service_id,
                                        product_category_id: rr.product_category_id,
                                        serviced_truck_category_id: rr.serviced_truck_category_id,
                                        charge_type: rr.charge_type, 
                                        unit: rr.unit,
                                        service_item_id: rr.service_item_id,
                                        facility_category_id: rr.facility_category_id,
                                        range_uom: rr.range_uom,
                                        lower_unit_limit: rr.lower_unit_limit,
                                        higher_unit_limit: rr.higher_unit_limit,
                                        facility_id: rr.facility_id).all
      deletable_rrs = [rr] + rrs
    elsif Date.today < rr.start_date && Date.today < rr.end_date
      previous_rating_rule = contract.rating_rules.where(lane_service_id: rr.lane_service_id,
                                                         product_category_id: rr.product_category_id,
                                                         serviced_truck_category_id: rr.serviced_truck_category_id,
                                                         charge_type: rr.charge_type,
                                                         unit: rr.unit,
                                                         service_item_id: rr.service_item_id,
                                                         facility_category_id: rr.facility_category_id,
                                                         range_uom: rr.range_uom,
                                                         lower_unit_limit: rr.lower_unit_limit,
                                                         higher_unit_limit: rr.higher_unit_limit,
                                                         facility_id: rr.facility_id).reject{|r| r.id == rr.id}.last
      previous_rating_rule.update_attributes(revised: false) if previous_rating_rule.present?
      deletable_rrs = [rr]
    else
      deletable_rrs = [rr]
    end
    deletable_rrs
  end

  def set_second_level_menu_to_service_provider
    @show_second_level_menu = true
    @selected_nav_link      = "service_provider"
  end

  def get_current_company_and_contract
    @current_company = current_company
    @contract = @current_company.find_contract(params[:contract_id].to_i, @contract_type)
  end

  def service_items
    return unless @contract.defined_by_supplementary_service?
    if @contract_type == VENDOR
      _service_id = @contract.provided_service&.service&.id
      overriden_provided_service = @contract.customer&.all_provided_services&.find_by_service_id(_service_id) if @contract.customer.present? && _service_id.present?
      @service_items = overriden_provided_service&.service_items if overriden_provided_service.present?
    else
      @service_items =  @contract.provided_service&.service_items
    end
    @service_items = @service_items&.where(active: true).presence || []
    @service_items
  end

  def set_contract_type
    if params[:type].present? && params[:type] == VENDOR
      @contract_type = VENDOR
    elsif params[:type].present? && params[:type] == CUSTOMER
      @contract_type = CUSTOMER
    elsif params[:type].present? && params[:type] == MEDIATOR
      @contract_type = MEDIATOR
    else
      @contract_type = GENERAL_CONTRACT
    end
  end

  def set_charge_type
    if params[:charge_type].present?
      charge_type = params[:charge_type]
      if charge_type == RatingRule::NEW_ADDITIONAL_CHARGE_TYPE
        @charge_type = @contract.additional_charge_types.first
      elsif edit_allowed?(charge_type)
        @charge_type = charge_type
      else
        flash[:error] = "Invalid charge type #{charge_type}"
        redirect_to edit_rates_contract_path(@contract, :type => @contract_type)
      end
    else
      @charge_type = RatingRule::FREIGHT_CHARGE
    end
  end

  def edit_allowed?(charge_type)
    @contract.additional_charge_types.include?(charge_type)
  end
end
