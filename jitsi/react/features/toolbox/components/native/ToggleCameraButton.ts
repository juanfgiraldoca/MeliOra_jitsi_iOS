import { connect } from 'react-redux';

import { IReduxState } from '../../../app/types';
import { openSheet } from '../../../base/dialog/actions';
import { getFeatureFlag } from '../../../base/flags/functions';
import { translate } from '../../../base/i18n/functions';
import { IconCameraRefresh } from '../../../base/icons/svg';
import { toggleCameraFacingMode } from '../../../base/media/actions';
import { MEDIA_TYPE } from '../../../base/media/constants';
import AbstractButton, { IProps as AbstractButtonProps } from '../../../base/toolbox/components/AbstractButton';
import { getLocalTrack, isLocalTrackMuted } from '../../../base/tracks/functions.native';
import { refreshCameraSource, selectCameraSource } from '../../../mobile/meliora-camera/actions';
import { CameraSource, IMeliOraCameraState } from '../../../mobile/meliora-camera/reducer';

import MeliOraCameraSourceMenu from './MeliOraCameraSourceMenu';

/**
 * The type of the React {@code Component} props of {@link ToggleCameraButton}.
 */
interface IProps extends AbstractButtonProps {
    _camera: IMeliOraCameraState;
    _hasLocalTrack: boolean;
    /**
     * Whether the current conference is in audio only mode or not.
     */
    _lowBandwidthMode: boolean;
    _offerBFL: boolean;

    _unifiedCameraSelector: boolean;

    /**
     * Whether video is currently muted or not.
     */
    _videoMuted: boolean;
}

/**
 * An implementation of a button for toggling the camera facing mode.
 */
class ToggleCameraButton extends AbstractButton<IProps> {
    override accessibilityLabel = 'toolbar.accessibilityLabel.toggleCamera';
    override icon = IconCameraRefresh;
    override label = 'toolbar.toggleCamera';

    componentDidMount() {
        if (this.props._unifiedCameraSelector) {
            this.props.dispatch(refreshCameraSource(this.props._offerBFL));
        }
    }

    componentDidUpdate(previous: IProps) {
        if (this.props._unifiedCameraSelector
            && ((!previous._hasLocalTrack && this.props._hasLocalTrack)
             || previous._offerBFL !== this.props._offerBFL)) {
            this.props.dispatch(refreshCameraSource(this.props._offerBFL));
        }
    }

    /**
     * Handles clicking / pressing the button.
     *
     * @override
     * @protected
     * @returns {void}
     */
    override _handleClick() {
        if (!this.props._unifiedCameraSelector) {
            this.props.dispatch(toggleCameraFacingMode());

            return;
        }
        const { active, offered } = this.props._camera;

        if (offered.length === 2) {
            const target = offered.find((source: CameraSource) => source !== active);

            if (target) {
                this.props.dispatch(selectCameraSource(target));
            }
        } else if (offered.length > 2) {
            this.props.dispatch(openSheet(MeliOraCameraSourceMenu));
        }
    }

    /**
     * Indicates whether this button is disabled or not.
     *
     * @override
     * @protected
     * @returns {boolean}
     */
    _isDisabled() {
        const mutedExternalSelection = this.props._unifiedCameraSelector
            && this.props._videoMuted
            && (this.props._camera.active === 'bfl' || this.props._camera.active === 'unavailable');

        return this.props._lowBandwidthMode || (this.props._videoMuted && !mutedExternalSelection)
            || (this.props._unifiedCameraSelector
             && (!this.props._hasLocalTrack || this.props._camera.pending
              || this.props._camera.offered.length < 2
              || this.props._camera.active === 'unknown'));
    }
}

/**
 * Maps (parts of) the redux state to the associated props for the
 * {@code ToggleCameraButton} component.
 *
 * @param {Object} state - The Redux state.
 * @private
 * @returns {{
 *     _lowBandwidthMode: boolean,
 *     _videoMuted: boolean
 * }}
 */
function _mapStateToProps(state: IReduxState) {
    const { enabled: audioOnly } = state['features/base/low-bandwidth-mode'];
    const tracks = state['features/base/tracks'];

    return {
        _unifiedCameraSelector: Boolean(getFeatureFlag(state, 'meliora.unified-camera-selector', false)),
        _offerBFL: Boolean(getFeatureFlag(state, 'meliora.bfl-camera-offered', false)),
        _hasLocalTrack: Boolean(getLocalTrack(tracks, MEDIA_TYPE.VIDEO)?.jitsiTrack),
        _camera: state['features/mobile/meliora-camera'],
        _lowBandwidthMode: Boolean(audioOnly),
        _videoMuted: isLocalTrackMuted(tracks, MEDIA_TYPE.VIDEO)
    };
}

export default translate(connect(_mapStateToProps)(ToggleCameraButton));
