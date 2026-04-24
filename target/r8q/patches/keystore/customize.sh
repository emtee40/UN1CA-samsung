LOG_STEP_IN "- Applying keystore fix"
SMALI_PATCH "system" "system/framework/services.jar" \
            "smali/com/android/server/locksettings/LockSettingsService.smali" "return" \
            'isEnablePrevCredential()Z' 'false'
LOG_STEP_OUT
