
<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoice">
Hello,

Invoice# <xsl:value-of select="number"/> has been canceled.

Details of canceled invoice are as below.

Billed by:  <xsl:value-of select="vendor-name"/>:<xsl:value-of select="vendor-facility-name"/>
Shipper  :  <xsl:value-of select="shipper-name"/>:<xsl:value-of select="customer-facility-name"/>
Customer :  <xsl:value-of select="customer-name"/>


For more details on the invoice, please check invoice online.</td></tr>

Powered by www.shipx.in


</xsl:template>
</xsl:stylesheet>

