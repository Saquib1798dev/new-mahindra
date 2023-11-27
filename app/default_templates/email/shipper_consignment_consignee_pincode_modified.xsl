<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">

Hello,

Consignee Pincode for consignment# <xsl:value-of select="number"/> has been modified.

For more details on the consignment, please check consignment online.
--
Powered by www.shipx.in

</xsl:template>
</xsl:stylesheet>