<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Your shipment Dispatch details:
Invoice# :<xsl:value-of select="invoice-number"/>;
LR# :<xsl:value-of select="number"/>;
Origin :<xsl:value-of select="origin-full-name"/>;
Destination :<xsl:choose><xsl:when test= "destination-facility-full-name != ''"><xsl:value-of select="destination-facility-full-name"/>;</xsl:when><xsl:otherwise>Destination :<xsl:value-of select="destination-full-name"/>;</xsl:otherwise></xsl:choose>
Dispatched On :<xsl:value-of select="dispatch-date"/>;
ETA :<xsl:value-of select="original-eta"/>;
Driver :<xsl:value-of select="driver-contact-info"/>. 
Kindly receive the material at site and complete the Mobile App receipt activity.
</xsl:template>
</xsl:stylesheet>
