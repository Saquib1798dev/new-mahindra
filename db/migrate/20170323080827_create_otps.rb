class CreateOtps < ActiveRecord::Migration
  def change
    create_table :otps do |t|
      t.string :mobile_number
      t.integer :driver_id
      t.string :remote_ip_address
      t.string :otp
      t.datetime :otp_expiry_at

      t.timestamps
    end
  end
end
