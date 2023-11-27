class Integration::InventoriesController < Integration::IntegrationsController 
  before_filter :authenticate_api_user
  #ssl_required :move, :list

  def adjust
    inv_upd_queue = get_inventory_update_queue_for_adjustment(params[:adjust_location_inventory])
    raise ActiveRecord::RecordNotFound, "Invalid input" unless inv_upd_queue

    inv_upd_queue.update(validated=false, check_for_snap_shot=false)
    render_response(inv_upd_queue.to_xml(methods: adjust_out_attributes, root: 'adjust_location_inventory'))
  end

  def move
    inv_upd_queue = get_inventory_update_queue(params[:move_location_inventory])
    raise ActiveRecord::RecordNotFound, "Invalid input" unless inv_upd_queue

    inv_upd_queue.update(validated=false, check_for_snap_shot=false)

    render_response(inv_upd_queue.to_xml(methods: move_out_attributes, root: 'move_location_inventory'))
  end

  def list
    product_id, owner_id, facility_id = extract_data(params[:location_inventory])
    location_inventory = Inventory.node_inventory(facility_id, product_id, owner_id, only_available=true).presence || {}

    render_response(location_inventory.to_xml(only: {}, methods: list_out_attributes, root: 'location_inventories'))
  end

  def status
    attrs = params[:inventory] || {}
    products_attr = attrs[:products]
    facility = current_company.facilities_for(attrs[:facility_id], attrs[:facility_code], nil).first
    products = get_products(products_attr)
    validate_input_data(facility, products)

    inventories = []

    products.each do |product|
      inventories << inventory_for(facility, product,products_attr[:product][:owner_id])
    end
    render_response(inventories.first.to_xml(only: {}, methods: [], root: 'inventory_list'))
  end

  private
    def get_inventory_update_queue(hash)
      return nil if hash.blank?
      InventoryUpdateQueue.new.tap do |q|
        move_in_attributes.each do |attr|
          q.send(attr.to_s + "=", hash[attr])
        end

        q.facility_id = @current_user.try(:facility_id)
        q.operation_date = Time.current
        q.operation = Inventory::INVENTORY_MOVE
        q.operator = InventoryUpdateQueue::MOVE
      end
    end

    def get_inventory_update_queue_for_adjustment(hash)
      return nil if hash.blank?
      InventoryUpdateQueue.new.tap do |q|
        adjust_in_attributes.each do |attr|
          q.send(attr.to_s + "=", hash[attr])
        end

        q.facility_id = @current_user.try(:facility_id)
        q.operation_date = Time.current
        q.operation = Inventory::INVENTORY_ADJUSTMENT
        if q.tran_quantity.to_f >= 0.0
           q.operator = InventoryUpdateQueue::ADD
        else
           q.operator = InventoryUpdateQueue::REMOVE
           q.tran_quantity = q.tran_quantity.to_f.abs
        end
      end
    end


    def move_in_attributes
        [:manufacturer_id, :product_name, :owner_id, :tran_quantity, :reason_code, :adjustment_notes] + 
            [:source_location, :source_inventory_reference, :target_location, :target_inventory_reference]
    end

    def move_out_attributes
        [:manufacturer_id, :product_id, :product_name, :owner_id, :facility_id, :source_location, :source_quantity, :target_location, :target_quantity, :source_inventory_reference, :target_inventory_reference]
    end

    def adjust_in_attributes
        [:manufacturer_id, :product_name, :owner_id, :tran_quantity, :reason_code, :adjustment_notes] + 
            [:source_location, :source_inventory_reference]
    end

    def adjust_out_attributes
        [:manufacturer_id, :product_id, :product_name, :owner_id, :facility_id, :source_location, :source_quantity, :source_inventory_reference]
    end

    def extract_data(params)
      return nil if params.blank?
      product = Product.get_product(params[:product_id], params[:manufacturer_id], params[:product_name])
      owner_id = params[:owner_id]
      facility_id = @current_user.try(:facility_id)
      raise ActiveRecord::RecordNotFound, "Invalid input" if [product, owner_id, facility_id].include?(nil)
      return [product.id, owner_id, facility_id]
    end

    def list_out_attributes
      [:manufacturer_id, :product_id, :product_name, :owner_id, :location, :quantity, :inventory_reference]
    end

    def get_products(attrs)
      products = []
      product_params_arr = attrs[:product] if attrs.present? && attrs.is_a?(Hash)
      product_params_arr = [product_params_arr] if !product_params_arr.is_a?(Array)
      product_params_arr = product_params_arr.map(&:presence).compact

      product_params_arr.each do |_param|
      	manufacturer = current_company.customer_companies_for(_param[:manufacturer_id], _param[:manufacturer_code], nil).first
        product = Product.get_product(_param[:product_id], manufacturer.id, _param[:product_name]) if manufacturer.present?
        raise APIError.new(message: "Could not determine product with input - #{manufacturer.code}, #{_param[:product_name]}(manufacturer code, product name)", status: APIError::RecordInvalid) if !product.present?
        products << product
      end
      products
    end

    def validate_input_data(facility, products)
      errors = []
      errors << 'Invalid input! Product not found' if products.blank?
      errors << 'More than one product added as input!' if products.present? && products.size > 1
      errors << 'Could not determine facility with the input provided' if facility.blank?
      raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
    end

    def inventory_for(facility, product,owner_id)
      inv = {facility_id: facility.id, :facility_code => facility.code}
      onhand = Inventory.node_inventory(facility.id, product.id, owner_id, only_available=true).map(&:quantity).sum

      allocated = Lr.where(consignor_address_id: facility.id, state: Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY).
                     eager_load(:lr_contents).where('lr_contents.product_id = ?', product.id).
		     map(&:lr_contents).
		     flatten.map(&:units).sum

      expected = Lr.where(consignee_address_id: facility.id, state: Lr::SHIPMENT_SUMMARY_REPORT_STATUSES).
                     eager_load(:lr_contents).where('lr_contents.product_id = ?', product.id).
		     map(&:lr_contents).
		     flatten.map(&:units).sum

      inv[:inventory] = { product_id: product.id, product_name: product.name, product_description: product.display_name, 
	             onhand: onhand, allocated: allocated, expected: expected }
      return inv
    end

end
