<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Pick up information is recorded for consignment# <xsl:value-of select="number"/> created for request <xsl:value-of select="quote-reference-number"/>.

Details of pick up are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Origin                : <xsl:value-of select="origin"/>
Destination           : <xsl:value-of select="destination"/>
Service               : <xsl:value-of select="service-name"/>
Vehicle#              : <xsl:value-of select="pickup-vehicle-number"/>
Driver Name           : <xsl:value-of select="driver-contact-info"/>
</xsl:template>
</xsl:stylesheet>
