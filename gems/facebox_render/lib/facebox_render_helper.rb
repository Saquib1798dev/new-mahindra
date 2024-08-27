module FaceboxRenderHelper

  def facebox_link_to(name, options = {}, html_options = nil)
    url = options[:url]
    method = options[:method] || 'GET'
    authenticity_token = options[:authenticity_token]
    
    # Ensure html_options is a hash
    html_options = html_options || {}
    
    # Add data attributes for facebox and ajax settings
    html_options[:data] ||= {}
    html_options[:data][:facebox_url] = url
    html_options[:data][:facebox_method] = method
    html_options[:data][:authenticity_token] = authenticity_token
    
    # Use an onclick event to handle facebox and AJAX call
    html_options[:onclick] = <<~JS
      jQuery.facebox(function() {
        jQuery.ajax({
          url: '#{url}',
          type: '#{method}',
          data: {
            authenticity_token: '#{authenticity_token}'
          },
          dataType: 'script'
        });
      });
      return false;
    JS
    
    # Generate the link
    link_to(name, '#', html_options)
end


end