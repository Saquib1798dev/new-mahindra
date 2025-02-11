class Ledger < ActiveRecord::Base
  # stampable
  audited except: [:current_balance]  #Current balance should be derivable from ledger entries

  ENTITY_TYPE_VENDOR = "Vendor"
  ENTITY_TYPE_CUSTOMER = "Customer"
  ENTITY_TYPE_DRIVER = "Driver"
  ENTITY_TYPE_FACILITY = "Facility"

  SHORT_TERM_CREDIT = "Short Term Credit"

  belongs_to        :company
  belongs_to        :ledgerable,    polymorphic: true
  has_many          :ledger_entries, dependent: :destroy # This will have both dr & cr obviously
  has_many          :payments,    as: :payment_entity # This is used for recharge, ie cr. 
  validates         :ledger_type, inclusion:{ in: Proc.new { |led| led.class.ledger_types } }
  validates         :ledger_name, :min_balance, :max_balance, presence: true 
  validates         :min_balance, numericality: true
  validates         :max_balance, numericality: {greater_than: :min_balance, message: " should be more than min balance"  }
  has_many          :events,                     :as => :eventable,   :dependent => :destroy
  has_many          :message_details,            :as => :messageable

  validate          :validate_current_balance, :if => Proc.new { |l| (l.max_balance_changed? || l.min_balance_changed?) }

  # attr_accessible   :current_balance, :ledger_name, :min_balance, :max_balance, :active, :ledgerable_id, :ledgerable_type

  def self.ledger_type_categories
    @ledger_type_categories ||= CategoryCode.code_objects_for(CategoryCode::LEDGER_TYPE)
  end

  def self.ledger_types
    Ledger.ledger_type_categories.map(&:name)
  end

  def self.ledger_types_for(entity_type)
    Ledger.ledger_type_categories.select{|c| c.reference_2.to_s.split(",").map(&:strip).include?(entity_type)}.map(&:name)
  end

  def validate_current_balance
   if max_balance_changed? || min_balance_changed?
     errors.add(:base, 'Maximum Balance should be greater than current balance.') if current_balance.to_f > read_attribute(:max_balance).to_f
     errors.add(:base, 'Minimum Balance should be greater than current balance.') if current_balance.to_f < read_attribute(:min_balance).to_f
   end
  end

  def credit!(_desc, _amount, _ledger_entry_entity=nil)
    amount = _amount.to_f.round(2)
    # Update first to lock this ledger. 
    logger.info("Credit params are _payment: #{_ledger_entry_entity.id.to_s}, #{_amount.to_s}, _amount = #{_amount.to_s}")
    
    self.lock!
    raise_exception ("Ledger is deactivated") and return  if !active
    raise_exception ( "Only positive amount supported" ) and return if amount <= 0 
    raise_exception ("Not allowed as exceeds maximum balance") and return if self.current_balance.to_f + amount.to_f > self.max_balance.to_f
    entry = ledger_entries.where(entry_type: LedgerEntry::CREDIT, ledger_entry_entity_id:_ledger_entry_entity&.id, ledger_entry_entity_type: _ledger_entry_entity.class.name)
    # Following line will need to change if some day payment is allowed to change. For now, assumed that payment for wallet cannot be changed.
    raise_exception  "Credit entry already exists for this payment" and return if entry.present? && _ledger_entry_entity.is_a?(Payment)
    add_ledger_entry(_desc, amount, current_balance, LedgerEntry::CREDIT, _ledger_entry_entity&.id, _ledger_entry_entity.class.name)
    self.update_attributes!(current_balance: current_balance.to_f + amount.to_f)
  end   

  def debit!(_desc, _amount, _ledger_entry_entity=nil)
    amount = _amount.to_f.round(2)
    raise_exception "Ledger is deactivated" and return if !active
    self.lock!
    raise_exception "Only Positive amount supported" and return  if amount <= 0
    raise_exception "Not allowed. Low Balance" and return if self.current_balance.to_f - amount.to_f < self.min_balance.to_f
    entry = ledger_entries.where(entry_type: LedgerEntry::DEBIT, ledger_entry_entity_id: _ledger_entry_entity&.id, ledger_entry_entity_type: _ledger_entry_entity.class.name)
    raise_exception "Debit entry already exists for this payment" and return if entry.present?
    add_ledger_entry(_desc, amount, current_balance, LedgerEntry::DEBIT, _ledger_entry_entity&.id, _ledger_entry_entity.class.name)
    self.update_attributes!(current_balance: current_balance.to_f - amount.to_f)
  end

  def is_credit_wallet?
    ledger_type == SHORT_TERM_CREDIT
  end

  def deactivate!
    raise_exception "Ledger is already deactivated" and return if !active
    self.lock!
    add_ledger_entry("Account Deactivated",current_balance, current_balance, LedgerEntry::DEBIT, nil, nil)
    self.update_attributes!(current_balance: 0, active: false)
  end

  def activate!
    raise_exception "Ledger is already activated" and return if active
    self.lock!
    add_ledger_entry("Account Reactivated", 0, 0, nil, nil, nil)
    self.update_attributes!(current_balance: 0, active: true)
  end
  
  # NOT USED and NOT TESTED. Leaving it for now.
  def reverse!(_payment)
    # Someday if we start editing payments for ledger accounts, this is going to get messy
    self.lock!
    past_entries = _payment&.ledger_entries

    # Reversal can happen for payment as well for recharge (which is payment as well)

    # Ideally we should not need as much calcuation as below and directly just reverse amount. But
    # doing this to be extra cautious. Better to raise_exception alert and let somebody debug instead of 
    # recording errorneous

    residual_amount = past_entries_amount(past_entries, LedgerEntry::CREDIT) - past_entries_amount(past_entries, LedgerEntry::DEBIT)

    raise_exception "Nothing to reverse. Probably already reversed." and return if residual_amount == 0
    raise_exception "Payment amount does not match amount recorded in ledger previously" and return unless residual_amount == _payment.amount.to_f - _payment.tds_amount.to_f

    if _payment.payment_entity_type = 'Ledger' && residual_amount < 0 # Payment entity type will be Ledger for recharges
      raise_exception "Credit payment being reversed while debit payment exists in ledger entries" and return
    elsif !_payment.payment_entity_type = 'Ledger' && residual_amount > 0 
      raise_exception "Debit Payment being reversed while credit payment exists in ledger entries" and return
    end

    desc = "Reversal of #{_payment.shipx_payment_reference.presence || _payment.id}"

    if residual_amount > 0 # Credit more than debit
      debit!(desc, _payment.amount.to_f.round(2) - _payment.tds_amount.to_f.round(2), _payment)
    else
      credit!(desc, _payment.amount.to_f.round(2) - _payment.tds_amount.to_f.round(2), _payment)
    end
  end

  def payment_enabled?
    company.is_payment_enabled?
  end

  def ledger_for
    return ENTITY_TYPE_DRIVER if ledgerable_type == 'Driver'
    return ENTITY_TYPE_CUSTOMER if ledgerable_type == 'Company' && company&.customer_ids.include?(ledgerable_id) # For customers only company level ledger supported. Not facility level. So, if facility level, it will be ledger for vendor
    return ENTITY_TYPE_FACILITY if ledgerable_type == 'facility' && company.id == ledgerable.company.id
    return ENTITY_TYPE_VENDOR  
    # Ledger for current company is not allowed. 
    # Add more ifs if more ledgerable type appears
  end

  def number
    return ledger_name
  end

  def pending_recharges
    payments.where(status: Payment::STATUS_TO_PAY, active: true)
  end
    
  
  # ONly applicable for recharges.
  def payor_payment_accounts(current_user=nil)
    return @payor_payment_accounts if @payor_payment_accounts.present?
    @payor_payment_accounts = ledger_for == ENTITY_TYPE_CUSTOMER ? ledgerable_payor_payment_accounts : company_payor_payment_accounts(current_user)
  end

  def payee_payment_accounts(current_user=nil)
    return @payee_payment_accounts if @payee_payment_accounts.present?
    @payee_payment_accounts =  ledger_for == ENTITY_TYPE_CUSTOMER ? company_payee_payment_accounts(current_user) : ledgerable_payee_payment_accounts
  end

  def get_payment_payor(current_company)
    ledger_for == ENTITY_TYPE_CUSTOMER ? ledgerable_company : company
  end

  def get_payment_payee(current_company)
    ledger_for == ENTITY_TYPE_CUSTOMER ? company : ledgerable_company
  end

  def payment_tids
    []
  end

  def update_payments(params)
    Ledger.transaction do
      payment_attributes = params.delete('payments')
      if payment_attributes['amount'].present?
        payment_attributes['sequence_number'] = payments.size + 100
        _build = payments.build(payment_attributes)
        _build.tds_amount = payment_attributes[:tds_amount] unless payment_attributes[:tds_percentage].present?
        _build.errors.full_messages.each{|e| errors.add(:base, e.to_s)} unless _build.valid?
        return unless _build.valid?
        status_paid_and_changed = _build.status_changed? && _build.status == Payment::STATUS_PAID
        save!
        return _build.id unless status_paid_and_changed
        if credit!("Wallet Recharge: #{_build.payment_mode} #{_build.payment_details}", (_build.amount.to_f - _build.tds_amount.to_f), _build)
          _build.id
        else 
          raise ActiveRecord::Rollback
        end
      end
    end
  end

# Added few methods below as they are required payment printxml
  def total_charge
    return 0
  end

  def total_balance_payable
    return 0
  end

  def status
    active? ? "Active" : "Deactivated"
  end

  def shipx_customer
    company&.shipx_customer
  end

  def payment_entity_detail
    "Wallet: #{ledger_name}"
  end

  def charges_summary_array(company)
    charges_summary_array =[]
    currency_code = company.shipx_customer.currency_code
    charges_summary_array.push(["Current Balance:  #{currency_code}  ", current_balance.to_f])
    charges_summary_array.push(["Pending Recharges:  #{currency_code}  ", total_pending_recharges.to_f])
    charges_summary_array.push(["Account Status: ", "Deactivated"]) if !active
    charges_summary_array
  end

  def total_pending_recharges
    pending_recharges.sum(:amount).to_f
  end

  def display_name
    "#{ledger_name} - (#{ledgerable.class.name}: #{ledgerable&.name})"
  end 
    
  private

  def company_payment_accounts
    company&.active_payment_accounts&.map{|pa| ["#{company&.name} (#{pa.display_payment_account})", pa.id ] }
  end

  def company_payor_payment_accounts(current_user)
    return @company_payor_payment_accounts if @company_payor_payment_accounts.present?
    @company_payor_payment_accounts =[]
    @company_payor_payment_accounts.push(company&.active_payor_payment_accounts&.map{|pa| ["#{company&.name} (#{pa.display_payment_account})", pa.id ] })
    @company_payor_payment_accounts.push(current_user&.facility&.active_payor_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } ) if current_user&.employed_by_id == company.id
    @company_payor_payment_accounts.flatten!(1)
    @company_payor_payment_accounts&.compact!
    @company_payor_payment_accounts
  end

  def company_payee_payment_accounts(current_user)
    return @company_payee_payment_accounts if @company_payee_payment_accounts.present?
    @company_payee_payment_accounts =[]
    @company_payee_payment_accounts.push(company&.active_payee_payment_accounts&.map{|pa| ["#{company&.name} (#{pa.display_payment_account})", pa.id ] })
    @company_payee_payment_accounts.push(current_user&.facility&.active_payee_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } ) if current_user&.employed_by_id == company.id
    @company_payee_payment_accounts.flatten!(1)
    @company_payee_payment_accounts&.compact!
    @company_payee_payment_accounts
  end

  def ledgerable_payment_accounts
    if ledgerable.is_a?(Driver)
      ledgerable&.active_payment_accounts.map{|pa|["#{ledgerable&.name}-#{ledgerable&.mobile_number} (#{pa.display_payment_account})", pa.id ] }
    else
      ledgerable&.active_payment_accounts.map{|pa|["#{ledgerable&.name} (#{pa.display_payment_account})", pa.id] }
    end
  end

  def ledgerable_payor_payment_accounts
    if ledgerable.is_a?(Driver)
      ledgerable&.active_payor_payment_accounts.map{|pa|["#{ledgerable&.name}-#{ledgerable&.mobile_number} (#{pa.display_payment_account})", pa.id ] }
    else
      ledgerable&.active_payor_payment_accounts.map{|pa|["#{ledgerable&.name} (#{pa.display_payment_account})", pa.id] }
    end
  end

  def ledgerable_payee_payment_accounts
    if ledgerable.is_a?(Driver)
      ledgerable&.active_payee_payment_accounts.map{|pa|["#{ledgerable&.name}-#{ledgerable&.mobile_number} (#{pa.display_payment_account})", pa.id ] }
    else
      ledgerable&.active_payee_payment_accounts.map{|pa|["#{ledgerable&.name} (#{pa.display_payment_account})", pa.id] }
    end
  end

  def ledgerable_company
    return if ledgerable.is_a?(Driver) #Nil for driver
    return ledgerable.company if ledgerable.is_a?(Facility)
    return ledgerable if ledgerable.is_a?(Company)
  end
    

  def add_ledger_entry(desc, amount, current_balance, entry_type, ledger_entry_entity_id, ledger_entry_entity_type)
    self.ledger_entries.build(amount: amount.to_f,
                    balance: entry_type == LedgerEntry::CREDIT ? current_balance.to_f + amount.to_f : current_balance.to_f - amount.to_f,
                    entry_type: entry_type, 
                    description: desc,
                    ledger_entry_entity_id: ledger_entry_entity_id,
                    ledger_entry_entity_type: ledger_entry_entity_type)
  end

  def past_entries_amount(past_entries, entry_type)
    past_entries.map{|e| e.amount if e.entry_type == entry_type}.compact.reduce(:+).to_f
  end

  def raise_exception(err)
    logger.info("Raising exception #{err.to_s}")
    errors.add(:base, err.to_s)
#    raise ActiveRecord::Rollback
#    raise err.to_s
  end
 

end

# == Schema Information
#
# Table name: ledgers
#
#  id              :integer          not null, primary key
#  ledgerable_id   :integer
#  ledgerable_type :string(255)
#  ledger_type     :string(20)
#  ledger_name     :string(50)
#  min_balance     :decimal(12, 3)
#  max_balance     :decimal(12, 3)
#  current_balance :decimal(12, 3)
#  active          :boolean
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  company_id      :integer
#
# Indexes
#
#  index_ledgers_on_ledgerable_type_and_ledgerable_id  (ledgerable_type,ledgerable_id)
#
