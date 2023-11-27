module PermissionedEntity 
  ANY_FACILITY = nil

  # Binary literals are good for permission bits as they are extendable later for other action based permission in child classes 
  # e.g CAN_EDIT_RATES = 0b000100 Then you can check if has permission for according modifications. For now we live with read & write

  def self.included(base) 

    base.has_many :permissions ,:as => :permissioned_entity, :dependent => :destroy , :class_name => '::EntityPermission'

    COMPANY_ROLES_LITERAL.each do |company_role_bits, company_role_sym| 
      define_method("permissioned_#{company_role_sym}_id") do 
        company_with_role(company_role_bits)
      end
      define_method("permissioned_#{company_role_sym}_id=") do |company_id|
        old_company_id = company_with_role(company_role_bits)
        if (old_company_id != company_id) 
          remove_participant(old_company_id,ANY_FACILITY,0,company_role_bits) if old_company_id.present?
          add_participant(company_id,ANY_FACILITY,default_company_permissions(company_role_bits),company_role_bits) if company_id.present?
        end
      end
      FACILITY_ROLES_LITERAL.each do |facility_role_bits,facility_role_sym| 
        define_method("permissioned_#{company_role_sym}_#{facility_role_sym}_id") do 
          company_id = company_with_role(company_role_bits)
          facility_id = facility_with_role(company_id, facility_role_bits)
        end
        define_method("permissioned_#{company_role_sym}_#{facility_role_sym}_id=") do |new_facility_id|
          old_company_id = company_with_role(company_role_bits)
          old_facility_id = facility_with_role(old_company_id,facility_role_bits)

          new_company_id = new_facility_id.present? ? Facility.find(new_facility_id).company_id : old_company_id

          if (old_company_id.present?)
            if (old_company_id != new_company_id) then 
              send "permissioned_#{company_role_sym}_id=" , new_company_id  
            else
              remove_participant(old_company_id,old_facility_id,0, company_role_bits,facility_role_bits) if old_facility_id.present?
            end
          end

          add_participant(new_company_id,new_facility_id,
            default_company_permissions(company_role_bits) | default_facility_permissions(facility_role_bits) , 
            company_role_bits,facility_role_bits) if new_facility_id.present?

        end
      end
    end
    define_method("permissioned_company_roles") do |company_id| 
      role_bits = company_role(company_id)
      readable_roles = []
      COMPANY_ROLES_LITERAL.each do |role_bit, role_sym| 
        if (role_bits & role_bit == role_bit) then 
          readable_roles.push role_sym
        end
      end
      readable_roles
    end

  end
  def default_company_permissions(company_role_bits) 
    READ
  end
  def default_facility_permissions(facility_role_bits) 
    READ_WRITE
  end
 

  #####
  #   Permission registered programatically at any level are considered hard_permissions
  #   Company level hard permissions are also hard permissions of all permissioned facilities in the company. 
  #   Facility level hard permission is applied to that facility alone. 
  #   Hard permissions at facility level are used to know if company has_permission
  #   Typically an entity is constrainted for a participant at only one level. (either facility or company).
  #####
  def add_participant(company_id,facility_id = ANY_FACILITY , permission_bits = READ,company_role_bits = 0 , facility_role_bits = 0 )
    raise Exception.new("Company_id must be passed") if company_id.blank?
    raise Exception.new("Company passed without specifying a role to it!") if (company_role_bits == 0) 
    raise Exception.new("facility passed without assigning a role to it!") if (facility_role_bits == 0 && facility_id.present?) 

    relevant_permissions = find_all_relevant_permissions(company_id, facility_id) # contains permission for passed facility or all facilities in the company already registered with some permission.

    company_permission = find_permission(company_id, ANY_FACILITY)
    if (relevant_permissions.blank?) then 
      # Create permission for passed company,facility
      p = build_new_permission(company_id,facility_id,permission_bits,company_role_bits,facility_role_bits) 
      if (facility_id.present? && company_permission.present?) # Absorb permissions at company level if it exists for this facility
        grant_bits(p,company_permission.permission_bits, company_permission.company_role_bits,company_permission.facility_role_bits) 
      end
    else
      if (company_permission.blank? && facility_id == ANY_FACILITY) 
        # All permissioned facilies in the company were fetched but no company level record exists. 
        # Create a company level permission record  with passed permissions
        company_permission = build_new_permission( company_id,facility_id,permission_bits,company_role_bits,facility_role_bits)
      end
      ## For all relevant permission records, grant passed permissions.
      relevant_permissions.each do |p| 
        grant_bits(p, permission_bits , company_role_bits, facility_role_bits)
      end
    end
    clear_meta
  end

  def remove_participant(company_id, facility_id = ANY_FACILITY, permission_bits = 0 , company_role_bits = 0 , facility_role_bits = 0) 
    if (company_id.blank?)
      raise Exception.new("Company_id must be passed")
    end
    facility_permission = find_permission(company_id,facility_id)
    company_permission = facility_id.present? ? find_permission(company_id,ANY_FACILITY) : facility_permission
    relevant_permissions = find_all_relevant_permissions(company_id,ANY_FACILITY)

    if facility_id.present? && facility_permission.present? 
      revoke_bits(facility_permission, permission_bits, company_role_bits , facility_role_bits )
      if (company_permission.present? ) then
        # Recompute company permission.
        revoke_bits(company_permission, permission_bits, company_role_bits , facility_role_bits)
        relevant_permissions.each do |perm|
          grant_bits(company_permission,perm.permission_bits,perm.company_role_bits,perm.facility_role_bits)
        end
      end
    elsif (facility_id.blank?)
      # Revoke from all facilies of the company
      relevant_permissions.each do |perm|
        revoke_bits(perm, permission_bits, company_role_bits, facility_role_bits)
      end
    end
  end

  def cleanup_permissions
    deletable_permissions = permissions.select do |perm| 
      perm.permission_bits == 0 || perm.company_role_bits == 0 || (perm.facility_id.present? && perm.facility_role_bits == 0)
    end
    permissions.delete(*deletable_permissions) if deletable_permissions.present?
  end

  def revoke_bits(permission, permission_bits, company_role_bits, facility_role_bits) 
    permission.permission_bits &= (~(permission_bits|READ))
    permission.company_role_bits &= (~company_role_bits)
    permission.facility_role_bits &= (~facility_role_bits)
  end

  def grant_bits(permission, permission_bits, company_role_bits, facility_role_bits) 
    permission.permission_bits |= (permission_bits|READ)
    permission.company_role_bits |= company_role_bits
    permission.facility_role_bits |= facility_role_bits
  end


  def build_new_permission(company_id,facility_id, permission_bits, company_role_bits, facility_role_bits) 
    permissions.build(:company_id => company_id , :facility_id => facility_id, 
      :permission_bits => (READ | permission_bits) ,
      :company_role_bits=> company_role_bits ,
      :facility_role_bits => facility_role_bits )
  end

  def company_has_role?(company_id, company_role_bits) 
    if (company_role(company_id) & company_role_bits == company_role_bits)
      return true
    else
      return false
    end
  end

  def facility_has_role?(facility_id, facility_role_bits) 
    if (facility_role(facility_id) & facility_role_bits == facility_role_bits ) then 
      return true 
    else 
      return false 
    end
  end

  def has_permission?(company_id,facility_id = ANY_FACILITY, permission_bits = READ)
    if (permission(company_id,facility_id) & permission_bits == permission_bits) 
      return true
    else
      return false
    end
  end

  def editable?(company_id,facility_id = ANY_FACILITY) 
    has_permission?(company_id,facility_id,READ_WRITE)
  end

  def readable?(company_id,facility_id= ANY_FACILITY) 
    has_permission?(company_id,facility_id)
  end

  def manageable?(company_id,facility_id = ANY_FACILITY) 
    has_permission?(company_id,facility_id, MANAGE)
  end

  def can_add_child_entities?(company_id,facility_id = ANY_FACILITY) 
    has_permission?(company_id,facility_id,MANAGE|ADD_CHILDREN)
  end

  def is_user_permitted?(user,permission_bits = READ)
    employed_by_id = user.employed_by.id

    if (user.facility.is_primary) then 
      permitted = has_permission?(employed_by_id,ANY_FACILITY, permission_bits)
    else
      f_ids          = user.facility_ids
      permitted = false; 
      f_ids.detect do |fid| 
        permitted ||= has_permission?(employed_by_id,fid,permission_bits)
      end
    end
    permitted
  end

  def companies_with_role(role_bits) 
    companies = []
    company_role_hash.each do |company_id,bits| 
      if (bits & role_bits == role_bits) then 
        companies.push company_id
      end
    end
    companies
  end

  def company_with_role(role_bits)
    companies_with_role(role_bits).first
  end

  def facilities_with_role(company_id, role_bits)
    facilities = []
    company_facility_hash[company_id].each do |facility_id|
      if (facility_role_hash[facility_id] & role_bits) != 0
        facilities.push facility_id
      end
    end
    facilities
  end

  def facility_with_role(company_id, role_bits)
    facilities_with_role(company_id, role_bits).first
  end

  def permission(company_id,facility_id=ANY_FACILITY) 
    if (facility_id.present?) 
      if (company_facility_hash[company_id].present? && company_facility_hash[company_id].include?(facility_id)) then 
        facility_permission_hash[facility_id] || 0 
      else
        0
      end
    else
      company_permission_hash[company_id] || 0 
    end
  end

  def company_role(company_id) 
    company_role_hash[company_id]
  end

  def facility_role(facility_id) 
    facility_role_hash[facility_id]
  end

  private

  def find_all_relevant_permissions(company_id, facility_id = ANY_FACILITY)
    permissions.select do |perm| 
      perm.company_id == company_id && (facility_id == ANY_FACILITY || perm.facility_id == facility_id)
    end
  end

  def find_permission(company_id,facility_id = ANY_FACILITY) 
    permissions.detect do |perm| 
      perm.company_id == company_id && perm.facility_id == facility_id
    end
  end

  def company_role_hash 
    if (@company_role_hash.blank?) 
      build_meta
    end
    @company_role_hash 
  end

  def facility_role_hash 
    if (@facility_role_hash.blank?) 
      build_meta
    end
    @facility_role_hash 
  end

  def company_permission_hash 
    if @company_permission_hash.blank?
      build_meta
    end
    @company_permission_hash
  end

  def facility_permission_hash
    if @facility_permission_hash.blank? 
      build_meta
    end
    @facility_permission_hash
  end

  def company_facility_hash
    if (@company_facility_hash.blank?)
      build_meta
    end
    @company_facility_hash
  end


  def clear_meta 
    @company_role_hash = nil 
    @company_permission_hash = nil 
    @facility_role_hash = nil 
    @facility_permission_hash = nil 
    @company_facility_hash = nil 
  end

  def build_meta
    @company_role_hash = Hash.new(0)
    @company_permission_hash = Hash.new(0)
    @facility_role_hash = Hash.new(0)
    @facility_permission_hash = Hash.new(0)
    @company_facility_hash = {}

    permissions.each do |p| 

      @company_role_hash[p.company_id] |= p.company_role_bits
      @company_permission_hash[p.company_id] |= p.permission_bits
      if (p.facility_id.present?)
        @company_facility_hash[p.company_id] ||= [] 
        @company_facility_hash[p.company_id].push(p.facility_id)
        @facility_role_hash[p.facility_id] |= p.facility_role_bits
        @facility_permission_hash[p.facility_id] |= p.permission_bits
      end
    end
    @company_facility_hash.default = [] 
  end


end
