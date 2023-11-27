class OtpChanges < ActiveRecord::Migration
  def up
    Otp.where('otp_expiry_at <  ?', DateTime.now - 1.day).delete_all
    rename_column :otps, :driver_id, :otpable_id if column_exists?(:otps, :driver_id)
    add_column :otps, :otpable_type, :string, after: :mobile_number unless column_exists?(:otps, :otpable_type)
    add_column :otps, :tag, :string unless column_exists?(:otps, :tag)
  end

  def down
    rename_column :otps, :otpable_id, :driver_id unless column_exists?(:otps, :driver_id)
    remove_column :otps, :otpable_type if column_exists?(:otps, :otpable_type)
    remove_column :otps, :tag if column_exists?(:otps, :tag)
  end
end
