class HoldType < ActiveRecord::Base  
    has_many :hold_type_task_types, dependent: :destroy
  	has_many :task_types, :class_name => "Ct::TaskType", :through => :hold_type_task_types
  	has_many :holds
  	has_many :ct_tasks, class_name: "Ct::Task"
  	has_many :default_holds, dependent: :destroy
  	has_many :subscribed_hold_type_privileges,   :dependent => :destroy
  	accepts_nested_attributes_for :subscribed_hold_type_privileges, :allow_destroy => true,
                                  :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }
  

  	validates_uniqueness_of           :hold_type, scope: [:entity_type],case_sensitive: false, :message => "^Hold Type is already taken"
  	validates_presence_of             :hold_type
	scope :search, ->(query) {where("hold_type like ? or entity_type like ? or logic_type like ?","%#{query}%","%#{query}%","%#{query}%")}
	scope :fetch_entity, ->(entity) {where("entity_type = ?",entity)}
	scope :fetch_mapped_hold_types, ->(entity,company_id) {joins(:task_types).where("hold_types.entity_type = ? and ct_task_types.company_id = ?",entity,company_id)}

	ENTITY_TYPE = { "Customer" => "Customer", 
					"Vendor" => "Vendor", 
					"Vehicle" => "Vehicle",
					"Consignment" => "Consignment",
					"Invoice" => "Invoice",
					"Request" => "Request",
					"Branch/Facilities" => "Branch",
					"Contract" => "Contract",
					"Trip" => "Trip",
          "InternalOrder" => "InternalOrder",
          "Supplementary ServiceOrder" => "SupplementaryServiceOrder",
          "Challan" => "Challan"
				}
	validates_inclusion_of :entity_type, :in => ENTITY_TYPE.map{|k,v| v}, message: "Entity type %{value} is not included in the list"

	def hold_exists?(entity_id)
		Hold.where(hold_type_id:self.id,entityable_id:entity_id).blank?
	end

	def self.hold_event_description(hold_type)
		name = find(hold_type).hold_type
		"Hold '#{name}' added"
	end

	def self.release_event_description(hold_type,type='removed')
		name = find(hold_type).hold_type
		"Hold '#{name}' #{type}"
	end

	def self.fetch_hold_type_by_entity(entity)
		where(entity_type:entity)
	end

	def hold_type_entity_type
		entity_type + " - " + hold_type
	end

  # TODO I repeat this subscription pattern everywhere, should extract this into a plugin
  def build_subscribed_hold_type_privileges
    if subscribed_hold_type_privileges.empty? # ie, called for the very first time
      CompanyPrivilege.all.map do |c|
        self.subscribed_hold_type_privileges.build(:company_privilege_id => c.id,
                                                 :is_subscribed => false)
      end
    else
      all_hold_type_privilege_ids        = CompanyPrivilege.all.map { |c| c.id }
      subscribed_privilege_ids         = subscribed_hold_type_privileges.map { |s| s.company_privilege_id }
      remaining_privilege_ids          = all_hold_type_privilege_ids - subscribed_privilege_ids

      remaining_privileges             = remaining_privilege_ids.map do |r|
        self.subscribed_hold_type_privileges.build(:company_privilege_id => r,
                                                 :is_subscribed => false)
      end
      subscribed_hold_type_privileges.map { |s| s.is_subscribed = s.new_record? ? false : true; s }.sort_by(&:company_privilege_id)
    end
  end

  def subscribed_privileges
    subscribed_hold_type_privileges.map { |s| s.description }
  end

  def update_privileges(params)
    privileges_params = params[:subscribed_hold_type_privileges_attributes]
    to_be_created     = privileges_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_deleted     = privileges_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    Company.transaction do
      to_be_created.each do |key, value|
        flag = self.subscribed_hold_type_privileges.create!(value) && flag
      end
      to_be_deleted.each do |key, value|
        scp = self.subscribed_hold_type_privileges.find_by_id(value['id'].to_i)
        if scp.present?
          flag = scp.destroy && flag
        end
      end
    end
    flag
  end

  def self.get_hold_types_for_entity(event_or_entity_type = nil, user)
    return [] unless event_or_entity_type.present?
    _event_type = case event_or_entity_type.split(".")[0]
          when "Lr" then "Consignment"
          when "Manifest" then ["Trip"]
          when "Company"  then ["vendor","customer"]
          when "Quote"  then ["Request"]
          else [event_or_entity_type.split(".")[0]]
          end
    if _event_type == "Consignment"
      CategoryCode.list_for(HOLD, false, user.employed_by_id).unshift(['Select Hold Type', nil])
    else
    self.where("entity_type in (?)", _event_type).map { |ht| [ht.hold_type, ht.id] }.unshift(['Select Hold Type', nil])
    end
  end

  def as_json(options = {})
   
    json_to_return = super(options)
    if options.has_key? :entity_id
      json_to_return[:hold_exists] = self.hold_exists?(options[:entity_id])
    end
    json_to_return
end


end

# == Schema Information
#
# Table name: hold_types
#
#  id          :integer          not null, primary key
#  hold_type   :string(255)
#  description :string(255)
#  entity_type :string(255)
#  logic_type  :string(255)
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime
#  updated_at  :datetime
#
