<xsl:stylesheet version="1.0" 
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Consignment# <xsl:value-of select="number"/> pickup recorded:
Vehicle# <xsl:value-of select="pickup-vehicle-number"/>.
Driver: <xsl:value-of select="driver-contact-info"/>.
<xsl:value-of select="origin-full-name"/> to <xsl:value-of select="destination-full-name"/>.
</xsl:template>
</xsl:stylesheet>
