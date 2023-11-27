<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

New vehicle# <xsl:value-of select="registration-number"/> has been created.

Details of new vehicle are as below.

Service Provider      : <xsl:value-of select="service-provider-name"/>
Owners name           : <xsl:value-of select="owners-name"/>
Type of Vehicle       : <xsl:value-of select="truck-category-name"/>
Managed by company    : <xsl:value-of select="managed-by-company-name"/>

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>