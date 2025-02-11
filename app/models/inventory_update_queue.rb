class InventoryUpdateQueue < ActiveForm
  include Xmlable

  attr_accessor   :manufacturer_id, :product_id, :owner_id, :facility_id, :location, :inventory_reference #inv identifiers
  attr_accessor   :fifo_no #inv attributes
  attr_accessor   :operation, :operation_date, :tran_quantity, :operator, :to_location, :to_inventory_reference  #transaction related
  attr_accessor   :submitted_from_form, :quantity_before, :quantity_after, :product_name, :hidden_product_name, :product_unit_type #UI related
  attr_accessor   :current_user_id, :reason_code, :manifest_id, :consignment_id, :additional_reference, :adjustment_notes #audit related
  attr_accessor   :source_quantity, :target_quantity

  ADD     = 'Add'
  REMOVE  = 'Remove'
  MOVE    = 'Move'
  VALID_OPERATORS = [ADD, REMOVE, MOVE]

  validates_presence_of     :manufacturer_id, :owner_id, :facility_id, :location
  validate                  :valid_product?
  validates_presence_of     :to_location, :if => Proc.new { |x| x.move? }
  validate                  :valid_location?, :if => Proc.new { |x| x.facility_id }

  validates_presence_of     :operation_date
  validates_inclusion_of    :operation, :in => Inventory::INVENTORY_OPERATIONS, :message => '^Invalid operation'
  validates_inclusion_of    :operator, :in => VALID_OPERATORS
  validate                  :valid_tran_quantity?, :if => Proc.new { |x| x.send :set_tran_quantity }
  validate                  :additional_validation_for_move, :if => Proc.new { |x| x.move? }

  validates_presence_of     :reason_code, :if => Proc.new { |x| x.operation == Inventory::INVENTORY_ADJUSTMENT || x.operation == Inventory::INVENTORY_MOVE }
  validates_inclusion_of    :reason_code, in: CategoryCode.codes_and_ids_for(ADJUSTMENT_REASON_CODE), message: '^Invalid Reason Code', :if => Proc.new { |x| x.reason_code.present? }
  validate                  :product_selected_from_auto_complete?, :if => Proc.new { |x| x.product_id && x.submitted_from_form }

  alias source_location location
  alias target_location to_location
  alias source_inventory_reference inventory_reference
  alias target_inventory_reference to_inventory_reference
  alias source_location= location=
  alias target_location= to_location=
  alias source_inventory_reference= inventory_reference=
  alias target_inventory_reference= to_inventory_reference=

  def self.update(inventory_update_queue, validated=false, check_for_snapshot=false)
    inventory_update_queue.update(validated, check_for_snapshot)
  end

  def self.build_from_inventory(_inventory)
    return InventoryUpdateQueue.new if _inventory.blank?

    InventoryUpdateQueue.new(:manufacturer_id => _inventory.manufacturer_id.try(:to_s),
                             :product_id => _inventory.product_id,
                             :owner_id => _inventory.owner_id.try(:to_s),
                             :facility_id => _inventory.facility_id.try(:to_s),
                             :location => _inventory.location,
                             :inventory_reference => _inventory.inventory_reference,
                             :quantity_before => _inventory.quantity,
                             :product_name => _inventory.product_name,
                             :hidden_product_name => _inventory.product_name,
                             :product_unit_type => _inventory.product_unit_type,
                             :fifo_no           => _inventory.fifo_no
                            )
  end

  def inventory(check_for_snapshot=false)
    _inventory = Inventory.find_inventory(product_id, owner_id, facility_id, location, inventory_reference)
    if check_for_snapshot 
      current_inventory_quantity = _inventory.try(:quantity).to_f
      raise ActiveRecord::StaleObjectError if quantity_before.to_f != current_inventory_quantity
    end
    _inventory
  end

  def update(validated=false, check_for_snapshot=false)
    raise ShipxException.new(errors.full_messages.join("\n"), self) unless validated || valid?

    source_inventory, target_inventory = nil, nil
    Inventory.transaction do
      source_inventory = get_or_build_inventory(check_for_snapshot) # throws error if snapshot changed
      source_tran_qty  = decrement? ? -1 * tran_quantity : tran_quantity
      source_inventory.quantity = (source_inventory.quantity + source_tran_qty).round(3)
      source_inventory.fifo_no = fifo_no
      source_inventory.updater_id = current_user_id

      source_inventory_audit = build_inventory_audit(source_inventory.quantity, source_tran_qty, target=false)
      source_inventory_audit.save!

      if move?
        target_inventory = get_or_build_target_inventory
        target_inventory.quantity += tran_quantity
        target_inventory.fifo_no = fifo_no
        target_inventory.updater_id = current_user_id

        target_inventory_audit = build_inventory_audit(target_inventory.quantity, tran_quantity, target=true)
        target_inventory_audit.save!
      end

      [source_inventory, target_inventory].compact.sort.each(&:save!) # deadlock prevention
      self.source_quantity = source_inventory.quantity
      self.target_quantity = target_inventory.try(:quantity)
    end
    source_inventory
  end

  def locations_list
    facility_id.present? && Facility.find_by_id(facility_id).try(:inventory_locations_list) || []
  end

  def inventory_reference=(value)
    @inventory_reference = value.present? ? value : ''
  end

  def move?
    operator == MOVE
  end

  # Hack for delayed job. 
  def new_record?
    false
  end

  def to_xml(options={})
    root_name = options[:root] || 'inventory_update_queue'

    Hash.new.tap do |h|
      options[:methods].to_a.each do |attr|
        h[attr] = self.send(attr)
      end
    end.to_xml(root: root_name)
  end

  private
  def set_tran_quantity
    if tran_quantity.is_a?(Numeric) || (tran_quantity.is_a?(String) && tran_quantity.is_numeric?)
      self.tran_quantity = tran_quantity.to_f
    else
      errors.add(:base, "Transaction quantity should be a valid number") && false
    end
  end

  def decrement?
    operator && [REMOVE, MOVE].include?(operator) # move FROM the location and hence decrement operation
  end

  def valid_tran_quantity?
    if tran_quantity <= 0
      errors.add(:tran_quantity, "^Transaction quantity should be greater than zero") 
    elsif submitted_from_form && decrement? && (quantity_before.to_f - tran_quantity) < 0
      errors.add(:tran_quantity, "^Transaction quantity more than available quantity") 
    elsif tran_quantity.to_i != tran_quantity 
      if !allow_float_quantity?
        errors.add(:tran_quantity, "^Decimal quantity not supported for the product") 
      elsif tran_quantity.precision > 3
        errors.add(:tran_quantity, "^Maximum 3 decimal positions allowed") 
      end
    end
  end

  def allow_float_quantity?
    Product.find_by_id(product_id).try(:allow_float_quantity?)
  end

  def product_selected_from_auto_complete?
    errors.add(:base, "Please select the product from auto complete") if hidden_product_name.present? && product_name != hidden_product_name
  end

  def valid_location?
    facility = Facility.find_by_id(facility_id)

    if !facility || !facility.track_inventory?
      errors.add(:location, "^Cannot change inventory for facility") 
    else
      errors.add(:location, "^Invalid location") if location && !facility.valid_location?(location)
      errors.add(:to_location, "^Invalid target location") if move? && to_location && !facility.valid_location?(to_location)
    end
  end

  def valid_product?
    product = Product.get_product(product_id, manufacturer_id, product_name)
    product.present? ? self.product_id = product.id : errors.add(:product, "^Invalid product")
  end

  def additional_validation_for_move
    errors.add(:base, "Source and target are same") if location == to_location && inventory_reference == to_inventory_reference
  end

  def get_or_build_inventory(check_for_snapshot=false)
    inventory(check_for_snapshot) || build_inventory(target=false)  # raise exception if snapshot check failed
  end

  def get_or_build_target_inventory
    target_inventory || build_inventory(target=true)
  end

  def target_inventory
    Inventory.find_inventory(product_id, owner_id, facility_id, to_location, to_inventory_reference)
  end

  def build_inventory(target=false)
    _location = target ? to_location : location
    _reference = target ? to_inventory_reference : inventory_reference
    Inventory.new(:manufacturer_id => Product.find(product_id).shipper_id,
                  :product_id => product_id,
                  :facility_id => facility_id,
                  :owner_id => owner_id,
                  :location => _location,
                  :inventory_reference => _reference,
                  :quantity => 0,
                  :creator_id => current_user_id)
  end

  def build_inventory_audit(current_qty, tran_qty, target=false)
    _location = target ? to_location : location
    _reference = target ? to_inventory_reference : inventory_reference
    InventoryAudit.new(:product_id => product_id,
                       :manufacturer_id => manufacturer_id,
                       :owner_id => owner_id,
                       :facility_id => facility_id,
                       :location => _location,
                       :inventory_reference => _reference,
                       :fifo_no => fifo_no,
                       :tran_quantity => tran_qty,
                       :quantity_after => current_qty,
                       :quantity_before => current_qty - tran_qty,
                       :operation => operation,
                       :reason_code => reason_code,
                       :manifest_id => manifest_id,
                       :consignment_id => consignment_id,
                       :adjustment_notes => adjustment_notes,
                       :operation_date => operation_date || Time.current,
                       :additional_reference => additional_reference,
                       :creator_id => current_user_id,
                       :updater_id => current_user_id)
  end

end
