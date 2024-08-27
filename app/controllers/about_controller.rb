class AboutController < ApplicationController
  before_action :set_body_id_for_about  # overiding value set by set_body_id filter
  before_action :set_selected_nav_link, :except => [:privacy_policy, :tos]
  #caches_action :us, :tos, :privacy_policy, :faq, :contact, :how, :solutions

  def us
    @page_title = PAGE_TITLE + " &raquo; About Us" 
    @selected_nav_link = "us"
  end

  def tos
  end

  def faq
    @nav_link_id="active"
  end

  def privacy_policy
  end

  def contact
    @nav_link_id="active"
  end

  def how
    @nav_link_id="active"
  end

  def solutions
    @page_title = PAGE_TITLE + " &raquo; Shipper Solutions" 
    @nav_link_id="active"
    @solutions_nav='shipper'
    render :action => 'shipper_solutions.html.erb'
  end

  def shipper_solutions
    @page_title = PAGE_TITLE + " &raquo; Shipper Solutions" 
    @nav_link_id="active"
    @solutions_nav='shipper'
  end

  def service_provider_solutions
    @page_title = PAGE_TITLE + " &raquo; Logistics Service Provider Solutions" 
    @nav_link_id="active"
    @solutions_nav='service_provider'
  end

  def api
    @nav_link_id="active"
  end

  def demo
    if params[:name].blank?
      raise "unknown demo"
      @src_name = nil
    else
      @src_name = "#{params[:name]}.swf"
    end
    render :layout => 'demo'
  end

  protected

  def set_body_id_for_about
    if !current_user || current_user.blank?
      @body_id = 'body-logged-out'
    end # default value is set from application controller.
  end

  def set_selected_nav_link
    if params[:action] != 'shipper_solutions' && params[:action] != 'service_provider_solutions'
      @selected_nav_link = params[:action]
    else
      @selected_nav_link = 'solutions'
    end
  end
end
