module PasswordValidator
  attr_accessor :password, :user

  module ClassMethods
    CHARS = ('a'..'z').to_a + ('0'..'9').to_a
    def generate_password
      return (1..6).map { CHARS[rand(CHARS.size)] }.join
    end

    def constraints
      nil
    end
    def for_single_use?
      return false
    end
    def password_expiration_interval
      nil
    end

    def save_password_history?
      true
    end

    def password_history_count
      # return cound of history password to check against
      nil
    end

    def password_minimum_change_interval
      # return in seconds (86400.seconds) or like 1.day
      nil
    end

    def ui_password_change_notifaction_time
      5.days
    end

  end

  def self.included(base)
    base.extend(ClassMethods)
  end

  def initialize(password)
    @password = password
  end

  def valid?
    return true
  end
end
