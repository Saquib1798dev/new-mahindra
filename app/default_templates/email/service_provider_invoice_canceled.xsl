
<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoice">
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

<tr><td colspan='2' style="width:100%;">Invoice# <xsl:value-of select="number"/> has been canceled.<br/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">Details of canceled invoice are as below.<br/><br/></td></tr>

<tr><td style="text-align:left;width:35%;">Billed by: </td><td style="padding-left:5px;">  : <xsl:value-of select="vendor-name"/>:<xsl:value-of select="vendor-facility-name"/><br/></td></tr>
<tr><td style="text-align:left;width:35%;">Shipper:</td><td style="padding-left:5px;">  : <xsl:value-of select="shipper-name"/>:<xsl:value-of select="customer-facility-name"/><br/></td></tr>
<tr><td style="text-align:left;width:35%;">Customer: </td><td style="padding-left:5px;">  : <xsl:value-of select="customer-name"/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">--<br/>
For more details on the invoice, please check invoice online.</td></tr>
<tr><td>--</td></tr>
<tr><td>Powered by www.shipx.in</td></tr>
</table>
</body>
</html>

</xsl:template>
</xsl:stylesheet>

