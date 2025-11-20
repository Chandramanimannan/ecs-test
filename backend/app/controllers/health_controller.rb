class HealthController < ApplicationController
  def up
    render html: "<html><body style='background:#28a745;color:white;font-family:Arial,sans-serif;display:flex;align-items:center;justify-content:center;height:100vh;'><div><h1>OK</h1><p>The service is healthy.</p></div></body></html>".html_safe
  end
end

