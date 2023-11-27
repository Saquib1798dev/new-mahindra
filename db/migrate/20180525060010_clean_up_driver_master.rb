class CleanUpDriverMaster < ActiveRecord::Migration
  def change
    Driver.where("length(mobile_number) < 10").update_all(company_id: 99999999)
    Driver.where("company_id != 99999999").group_by(&:mobile_number).each do |m_num, drivers|
      normalized_m_num = TranstechHelper.normalize_phone(m_num)
      if normalized_m_num.length != 12
        Driver.where(id: drivers).update_all(company_id: 99999999)
      else
        Driver.where(id: drivers).update_all(mobile_number: normalized_m_num) if m_num != normalized_m_num
        last_driver = drivers.sort_by(&:created_at).last
        last_driver.company_id = nil
        last_driver.save(validate: false)
        rest = drivers - [last_driver]
        Driver.where(id: rest).update_all(company_id: 99999999) if rest.present?
      end
    end
  end
end
