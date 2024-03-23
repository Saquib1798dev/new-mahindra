<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Mahindra Logistics
LR# :<xsl:value-of select="number"/> dispatched;
ETA :<xsl:value-of select="substring(original-eta, 1, 11)"/>;
PKGs:<xsl:value-of select="number-of-packages"/>;
Inv# :<xsl:value-of select="invoice-number"/>;
Driver#:<xsl:value-of select="driver-contact-info"/>
<!-- Origin :<xsl:value-of select="consignee-company-name"/>;-->
</xsl:template>
</xsl:stylesheet>
