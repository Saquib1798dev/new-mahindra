<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
<xsl:text>Dear valued customer,&#xA;</xsl:text>
Your shipment <xsl:value-of select="number"/>, has been delivered on <xsl:value-of select="delivered-at"/>.&#xA;Receiver details: <xsl:value-of select="consignee-display-name"/>&#xA;
Regards
-Mahindra Logistics
</xsl:template>
</xsl:stylesheet>

