<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
<xsl:template match="/eventable">
    <html>
      <head>
        <style type="text/css">
          html, body
          {
            font-family: Arial, sans-serif;
            font-size: 11.0pt;
            color: #585B5C;
          }
          .table, td, th 
          {
            font-family: Arial, sans-serif;
            font-size: 10.0pt;
          }
          .tableBorder {
            border: 1px solid #A3A3A3;
            border-top: 1px;
            -webkit-border-radius: 5px;
            -moz-border-radius: 5px;
            border-radius: 5px;
            -moz-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            -webkit-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            color: #444;
            overflow: hidden;
          }
        </style>
      </head>
      <body>
        <p><strong>Hello,</strong></p>
        <p><b>Vehicle <xsl:value-of select="pickup-vehicle-number"/> is Arriving to <xsl:value-of select="event-location"/>&#160;&#160;for VHC# <xsl:value-of select="number"/></b></p>
        <p><u><strong>Details of challan are as below:</strong></u>
          <table>
            <tr>
              <td>Service Provider </td>
              <td><b>:- <xsl:value-of select="service-provider-name"/></b></td>
            </tr>
            <tr>
              <td>Shipper </td>
              <td><b>:-<xsl:value-of select="shipper-name"/></b></td>
            </tr>
            <tr>
              <td>Origin </td>
              <td><b>:- <xsl:value-of select="origin"/></b></td>
            </tr>
            <tr>
              <td>Destination </td>
              <td><b>:- <xsl:value-of select="destination"/></b></td>
            </tr>
            <tr>
              <td>Total weight </td>
              <td><b>:- <xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/><</b></td>
            </tr>
            <xsl:if test="is-full-load = 'true'">
            <tr>
              <td>Vehicle Type</td>
              <td><b>:- <xsl:value-of select="truck-details"/><</b></td>
            </tr> 
            </xsl:if>
          </table>
      </body>
    </html>
</xsl:template>
</xsl:stylesheet>