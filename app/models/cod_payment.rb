class CodPayment < ActiveRecord::Base
	
	belongs_to :lr,           :foreign_key => :transport_order_id
	before_validation  				:set_amount, :on => :create
	validates_numericality_of :amount, 		 :greater_than => 0
	validates_presence_of 	  :is_payment_received,  message: '^Please confirm COD Payment received'
	validates      :payment_mode, :inclusion => { in: CategoryCode.payment_modes_for_cod_payment }
	before_save    :set_reference_name,  :if => Proc.new { |cod| cod.ref1_name.blank? || cod.ref2_name.blank? || cod.ref3_name.blank? }
  attr_accessor :payment_mode_type_category_code_id

	def short_details
    _detail = "#{amount} payed by #{payment_mode}"
    _detail += " (#{ref1_name}: #{ref1}, #{ref2_name}: #{ref2})" unless system_payment_mode == "Cash"
    _detail += " (#{notes})" if notes.present?
    _detail += " received by #{creator.try(:name)}"
  end

  def system_payment_mode
    read_attribute(:system_payment_mode).presence || payment_mode
  end

  def self.payment_mode_by_name(c = nil, company_id = nil, _name = nil)
    c.present? ? CategoryCode.where(:category => c, :name => _name, :company_id=> CategoryCode.category_code_companies(company_id)).where("reference_1 not in (?)", ["Wallet"]).last : nil
  end

  def self.cod_payment_modes(c=nil, company_id=nil, applicable_to = nil)
    c.present? ? CategoryCode.where(:category=> c, reference_2: [applicable_to, "Both"], :company_id=> CategoryCode.category_code_companies(company_id)).where("reference_1 not in (?)", ["Wallet"]).map{ |cat| cat.name } : []
  end

	private

	def set_amount
		self.amount = lr.cod_amount.to_f
	end

	def set_reference_name
    return unless ref1_name.blank? || ref2_name.blank? || ref3_name.blank?
    self.ref1_name = ref1_name.presence || get_ref1_name
    self.ref2_name = ref2_name.presence || get_ref2_name
  end

  def get_ref1_name
    case system_payment_mode
    when "Cheque" then "Cheque No"
    when "Fuel Card" then "Card No"
    when "Card" then "Card No"
    when "NEFT" then "Account No"
    when "DD" then "DD No"
    when "Cash" then ""
    else "Receipt No"
    end
  end

  def get_ref2_name
    system_payment_mode.include?("Card") ? "Issued By" : system_payment_mode == "Cash" ? "" : "Bank Name"
  end
end

# == Schema Information
#
# Table name: cod_payments
#
#  id                  :integer          not null, primary key
#  transport_order_id  :integer
#  amount              :decimal(12, 3)
#  is_payment_received :boolean
#  payment_mode        :string(255)
#  ref1                :string(255)
#  ref1_name           :string(255)
#  ref2                :string(255)
#  ref2_name           :string(255)
#  ref3                :string(255)
#  ref3_name           :string(255)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  notes               :string(255)
#  system_payment_mode :string(255)
#
