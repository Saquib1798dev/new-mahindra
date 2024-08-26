# == Schema Information
#
# Table name: inventories
#
#  id                  :integer          not null, primary key
#  manufacturer_id     :integer
#  product_id          :integer
#  owner_id            :integer
#  facility_id         :integer
#  quantity            :decimal(12, 3)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  lock_version        :integer          default(0)
#  location            :string(255)
#  inventory_reference :string(255)      default(""), not null
#  fifo_no             :string(12)
#
# Indexes
#
#  unique_inventory_index  (product_id,owner_id,facility_id,location,inventory_reference) UNIQUE
#

class InventoriesController < DesktopController
  before_action :set_menu_to_inventories
  before_action :get_inventory, :only=>[:audits, :move, :move_update]
  INDEX_PAGE_LIMIT = 100

  # filter_access_to [:adjust, :adjust_update, :index, :audits, :move, :move_update, :get_current_quantity, :get_facility_list ]

  def index
    @inventories = @current_user.all_inventory.paginate :page => params[:page], :per_page => INDEX_PAGE_LIMIT
    #flash.now[:notice] = "Showing the first #{INDEX_PAGE_LIMIT} records" if @inventories.size == INDEX_PAGE_LIMIT
  end

  def audits
    @facility, @manufacturer, @product, @owner, @location, @fifo_no = @inventory.facility , @inventory.manufacturer, @inventory.product, @inventory.owner, @inventory.location, @inventory.fifo_no
    @inventory_reference = @inventory.inventory_reference
    @audits = @inventory.audits.paginate :page => params[:page], :per_page => 30
  end

  def adjust
    params[:id].present? ? get_inventory : @inventory = nil
    @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)
  end

  def adjust_update
    @inv_upd_que = InventoryUpdateQueue.new(params[:inventory_update_queue])
    @inv_upd_que.operation_date = Time.current
    if @inv_upd_que.valid?
      begin
        @inventory = @inv_upd_que.update(validated=true, check_for_snapshot=true)
        flash.now[:notice] = "Update successful" 
        @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)
      rescue ActiveRecord::StaleObjectError
        @inv_upd_que.quantity_before = @inv_upd_que.inventory(check_for_snapshot=false).try(:quantity)||0
        @inv_upd_que.tran_quantity = 0
        @inv_upd_que.quantity_after = @inv_upd_que.quantity_before
        flash.now[:notice] = "Record updated by another process. Try again"
      end
    end
    render :action => 'adjust'
  end

  def move
    @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)
  end

  def move_update
    @inv_upd_que = InventoryUpdateQueue.new(params[:inventory_update_queue])
    @inv_upd_que.operation_date = Time.current
    unless @inv_upd_que.valid?
      render :action => 'move'
    else
      begin
        @inventory = @inv_upd_que.update(validated=true, check_for_snapshot=true)
        flash.now[:notice] = "Inventory successfully moved" 
        redirect_to inventories_path
      rescue ActiveRecord::StaleObjectError
        @inv_upd_que.quantity_before = @inv_upd_que.inventory(check_for_snapshot=false).try(:quantity)||0
        flash.now[:notice] = "Record updated by another process. Try again"
        render :action => 'move'
      end
    end
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]

#    if params[:q].present?
#      q = params[:q]
#      query = "(company:#{current_company.id} OR owner:#{current_company.id}) #{q}"
#      search1 = ActsAsXapian::Search.new([Inventory], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
#      search2 = ActsAsXapian::Search.new([Inventory], q,     :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
#      inventories1 = search1.results.collect { |result| result[:model] }
#      inventories2 = search2.results.collect { |result| result[:model] }
#      facility_ids = current_user.facility_ids
#      inventories2 = inventories2.present? ? inventories2.select { |inv| facility_ids.include?(inv.facility_id) } : []
#    else
#      inventories1 = inventories2 = []
#    end
#    @inventories = (inventories1+inventories2).reject { |inv| inv.nil? }.uniq.sort { |x, y| y.id <=> x.id }.paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE

    inventories = []
    if params[:q].present?
      q = params[:q]
      search = ActsAsXapian::Search.new([Inventory], q, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
      inventories = search.results.collect { |result| result[:model] }
      inventories = inventories.present? ? inventories.select {|inv| inv.present? && inv.visible_to(current_user) && inv.quantity != 0} : []
    end
    @inventories = inventories.compact.uniq.sort_by(&:id).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    render :action => 'index'
  end

  def get_current_quantity
    manufacturer_id = params[:manufacturer_id]
    product_id = params[:product_id]
    owner_id = params[:owner_id]
    facility_id = params[:facility_id]
    location = params[:location]
    inventory_reference = params[:inventory_reference].presence

    result = {current_quantity: 0, fifo_no: ""}
    unless manufacturer_id.blank? && product_id.blank? && owner_id.blank? && facility_id.blank? && location.blank?
      inventory = Inventory.find_inventory(product_id, owner_id, facility_id, location, inventory_reference)
      if inventory && inventory.visible_to(current_user)
        result[:current_quantity] = inventory.try(:quantity)
        result[:fifo_no] = inventory.try(:fifo_no).to_s
      end
    end
    render  :json => [result]
  end

  def get_facility_list
    facility_id = params[:facility_id]
    facility = current_user.inventory_facilities.select { |f| f.id == facility_id.to_i }.try(:first) if facility_id.present?
    @locations_list = facility && facility.inventory_locations_list || []

    respond_to do |format|
      format.html
      format.js
    end
  end

  private
  def get_inventory
    @inventory = Inventory.find_by_id(params[:id])
    unless @inventory && @inventory.visible_to(current_user)
      flash[:notice] = "Sorry, no such inventory found"
      redirect_to_referer_or_default inventories_path
    end
  end

end
