module Mobile
  class InventoriesController < MobileController
    # filter_access_to :move_inventory, require: :move_inventory_on_handheld
    # filter_access_to :putaway_inventory, require: :putaway_inventory_on_handheld
    # #filter_access_to :putaway_store_front_inventory, require: :putaway_store_front_inventory_on_handheld

    def move_inventory
      @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)

      if params[:inventory].present?

        if params[:inventory][:location].blank?
          @message = "Enter Location"
        elsif params[:inventory][:product_name].blank?
          @message = "Enter Valid SKU"
        elsif params[:inventory][:tran_quantity].blank?
          @message = "Enter Valid Qty"
        elsif CategoryCode.where("category = 'AdjustmentReasonCode' and name = 'Move'").blank?
          @message = "Move Resone Code is not available"
        else
          conditions = " location = ? and NULLIF(quantity, 0) and facility_id = ?"
          values = [params[:inventory][:location], current_user.facility_id]

          product_id = Product.find_by_name(params[:inventory][:product_name].split(":").first).try(:id)
          if product_id.present? 
            conditions << " AND product_id = ?"
            values << product_id
          else
            @message = "Enter Correct SKU"
          end

          cond_array = [] << conditions
          cond_array = cond_array + values
          @inventory = Inventory.where(*cond_array).last

          if @inventory.blank?
            @message = "Enter Valid Location"
          elsif (@inventory.quantity < params[:inventory][:tran_quantity].to_i) && params[:inventory][:tran_quantity].to_i == 0
            @message = "Enter Correct Qty"
          end

          if params[:inventory][:to_location].present? && Location.where(" name = ? and facility_id = ?",params[:inventory][:to_location].to_s, current_user.facility_id).blank?
            @message = "Enter Valid Location"
          elsif params[:inventory][:to_location].present? && @inventory.present?
            params[:inventory][:tran_quantity]       = params[:inventory][:tran_quantity].to_i
            params[:inventory][:manufacturer_id]     = @inventory.manufacturer_id
            params[:inventory][:facility_id]         = @inventory.facility_id
            params[:inventory][:reason_code]         = 'Move'
            params[:inventory][:owner_id]            = @inventory.owner_id
            params[:inventory][:operation]           = Inventory::INVENTORY_MOVE
            params[:inventory][:operator]            = InventoryUpdateQueue::MOVE
            params[:inventory][:submitted_from_form] = 'true'
            params[:inventory][:quantity_before]     = @inventory.quantity
            params[:inventory][:product_id]          = @inventory.product_id
            params[:inventory][:fifo_no]             = @inventory.fifo_no
            params[:inventory][:inventory_reference] = @inventory.inventory_reference
            @inv_upd_que = InventoryUpdateQueue.new(params[:inventory])
            @inv_upd_que.operation_date = Time.current
            unless @inv_upd_que.valid?
              render :action => 'move_inventory'
            else
              begin
                @inventory = @inv_upd_que.update(validated=true, check_for_snapshot=true)
                @message = "Inventory successfully moved"
              rescue ActiveRecord::StaleObjectError
                @inv_upd_que.quantity_before = @inv_upd_que.inventory(check_for_snapshot=false).try(:quantity)||0
                @message = "Record updated by another process. Try again"
                render :action => 'move_inventory'
              end
            end
          end
        end
        render json: { message: @message.presence || ''}
      end
    end

    def putaway_inventory
      @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)

      if params[:inventory].present?

        if params[:inventory][:product_name].blank?
          @message = "Enter Valid SKU"
        elsif params[:inventory][:tran_quantity].blank? || !(params[:inventory][:tran_quantity].is_numeric?)
          @message = "Enter Valid Qty"
        elsif Inventory.where(" location = ? and NULLIF(quantity, 0) and facility_id = ?","RD1", current_user.facility_id).blank?
          @message = "'RD1' location is not present in this Facility"
        elsif CategoryCode.where("category = 'AdjustmentReasonCode' and name = 'Move'").blank?
          @message = "'Move' Resone Code is not available"
        else
          conditions = " location = ? and NULLIF(quantity, 0) and facility_id = ?"
          values = ["RD1", current_user.facility_id]

          product_id = Product.find_by_name(params[:inventory][:product_name].split(":").first).try(:id)
          if product_id.present? 
            conditions << " AND product_id = ?"
            values << product_id
          else
            @message = "Enter Correct SKU"
          end

          cond_array = [] << conditions
          cond_array = cond_array + values
          @inventory = Inventory.where(*cond_array).last

          if @inventory.blank?
            @message = "Product is not match for putaway"
          elsif (@inventory.quantity < params[:inventory][:tran_quantity].to_i) && params[:inventory][:tran_quantity].to_i == 0
            @message = "Enter Correct Qty"
          end

          if params[:inventory][:to_location].present? && Location.where(" name = ? and facility_id = ?",params[:inventory][:to_location].to_s, current_user.facility_id).blank?
            @message = "Enter Valid Location"
          elsif params[:inventory][:to_location].present? && @inventory.present?
            params[:inventory][:location]            = "RD1"
            params[:inventory][:tran_quantity]       = params[:inventory][:tran_quantity].to_i
            params[:inventory][:manufacturer_id]     = @inventory.manufacturer_id
            params[:inventory][:facility_id]         = @inventory.facility_id
            params[:inventory][:reason_code]         = 'Move'
            params[:inventory][:owner_id]            = @inventory.owner_id
            params[:inventory][:operation]           = Inventory::INVENTORY_MOVE
            params[:inventory][:operator]            = InventoryUpdateQueue::MOVE
            params[:inventory][:submitted_from_form] = 'true'
            params[:inventory][:quantity_before]     = @inventory.quantity
            params[:inventory][:product_id]          = @inventory.product_id
            params[:inventory][:fifo_no]             = @inventory.fifo_no
            params[:inventory][:inventory_reference] = @inventory.inventory_reference
            @inv_upd_que = InventoryUpdateQueue.new(params[:inventory])
            @inv_upd_que.operation_date = Time.current
            unless @inv_upd_que.valid?
              @message = "Inventory is not moved"
            else
              begin
                @inventory = @inv_upd_que.update(validated=true, check_for_snapshot=true)
                @message = "Inventory successfully moved"
              rescue ActiveRecord::StaleObjectError
                @inv_upd_que.quantity_before = @inv_upd_que.inventory(check_for_snapshot=false).try(:quantity)||0
                @message = "Record updated by another process. Try again"
              end
            end
          end
        end
        render json: { message: @message.presence || ''}
      end
    end

    def putaway_store_front_inventory
      @inv_upd_que = InventoryUpdateQueue.build_from_inventory(@inventory)

      if params[:inventory].present?

        if params[:inventory][:product_name].blank?
          @message = "Enter Valid SKU"
        elsif params[:inventory][:tran_quantity].blank? || !(params[:inventory][:tran_quantity].is_numeric?)
          @message = "Enter Valid Qty"
        elsif Inventory.where(" location = ? and NULLIF(quantity, 0) and facility_id = ?","STORE-FRONT", current_user.facility_id).blank?
          @message = "'STORE-FRONT' location is not present in this Facility"
        elsif CategoryCode.where("category = 'AdjustmentReasonCode' and name = 'Move'").blank?
          @message = "'Move' Resone Code is not available"
        else
          conditions = " location = ? and NULLIF(quantity, 0) and facility_id = ?"
          values = ["STORE-FRONT", current_user.facility_id]

          product_id = Product.find_by_name(params[:inventory][:product_name].split(":").first).try(:id)
          if product_id.present? 
            conditions << " AND product_id = ?"
            values << product_id
          else
            @message = "Enter Correct SKU"
          end

          cond_array = [] << conditions
          cond_array = cond_array + values
          @inventory = Inventory.where(*cond_array).last

          if @inventory.blank?
            @message = "Product is not match for putaway"
          elsif (@inventory.quantity < params[:inventory][:tran_quantity].to_i) && params[:inventory][:tran_quantity].to_i == 0
            @message = "Enter Correct Qty"
          end

          if params[:inventory][:to_location].present? && Location.where(" name = ? and facility_id = ?",params[:inventory][:to_location].to_s, current_user.facility_id).blank?
            @message = "Enter Valid Location"
          elsif params[:inventory][:to_location].present? && @inventory.present?
            params[:inventory][:location]            = "STORE-FRONT"
            params[:inventory][:tran_quantity]       = params[:inventory][:tran_quantity].to_i
            params[:inventory][:manufacturer_id]     = @inventory.manufacturer_id
            params[:inventory][:facility_id]         = @inventory.facility_id
            params[:inventory][:reason_code]         = 'Move'
            params[:inventory][:owner_id]            = @inventory.owner_id
            params[:inventory][:operation]           = Inventory::INVENTORY_MOVE
            params[:inventory][:operator]            = InventoryUpdateQueue::MOVE
            params[:inventory][:submitted_from_form] = 'true'
            params[:inventory][:quantity_before]     = @inventory.quantity
            params[:inventory][:product_id]          = @inventory.product_id
            params[:inventory][:fifo_no]             = @inventory.fifo_no
            params[:inventory][:inventory_reference] = @inventory.inventory_reference
            @inv_upd_que = InventoryUpdateQueue.new(params[:inventory])
            @inv_upd_que.operation_date = Time.current
            unless @inv_upd_que.valid?
              @message = "Inventory is not moved"
            else
              begin
                @inventory = @inv_upd_que.update(validated=true, check_for_snapshot=true)
                @message = "Inventory successfully moved"
              rescue ActiveRecord::StaleObjectError
                @inv_upd_que.quantity_before = @inv_upd_que.inventory(check_for_snapshot=false).try(:quantity)||0
                @message = "Record updated by another process. Try again"
              end
            end
          end
        end
        render json: { message: @message.presence || ''}
      end
    end

  end
end
