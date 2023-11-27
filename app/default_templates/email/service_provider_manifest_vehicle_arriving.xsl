
<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/eventable">
    <html>
      <head>
          <style type="text/css">
              html, body
              {
                  font-family: Calibri;
                  font-size: 11.0pt;
                  color: #585B5C;
              }
              .table, td, th, a
              {
                font-family: Calibri;
                     font-size: 11.0pt;
              }
         </style>
      </head>
      <body>
<table>
<tr><td colspan='2' style="width:100%;">Hello,</td></tr>

<tr><td colspan='2' style="width:100%;">Vehicle <xsl:value-of select="vehicle-number"/> is Arriving to <xsl:value-of select="event-location"/>&#160;&#160;for Trip# <xsl:value-of select="number"/>.<br/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">Details of trip are as below.<br/><br/></td></tr>

<tr><td style="text-align:left;width:35%;">Service Provider</td><td style="padding-left:5px;">  : <xsl:value-of select="service-provider-name"/><br/></td></tr>
<tr><td style="text-align:left;width:35%;">Origin</td><td style="padding-left:5px;">  : <xsl:value-of select="origin-facility-name"/><br/></td></tr>
<tr><td style="text-align:left;width:35%;">Destination</td><td style="padding-left:5px;">  : <xsl:value-of select="final-destination-facility-name"/><br/></td></tr>
<tr><td style="text-align:left;width:35%;">Vehicle #</td><td style="padding-left:5px;">  : <xsl:value-of select="vehicle-number"/><br/></td></tr>


<tr><td colspan='2' style="width:100%;">--<br/>
For more details on the trip, please check trip online.</td></tr>
<tr><td>--</td></tr>
<tr><td>Powered by www.shipx.in</td></tr>
</table>
</body>
</html>

</xsl:template>
</xsl:stylesheet>

